# frozen_string_literal: true

require "json"
require "yaml"
require "open3"
require "rbconfig"
require "tmpdir"
require "fileutils"
require "rubygems"

ROOT = File.expand_path("..", __dir__)

def check(condition, message)
  raise message unless condition
end

skill_path = File.join(ROOT, "skills/branchproof/SKILL.md")
skill = File.read(skill_path)
frontmatter = YAML.safe_load(skill.split("---", 3).fetch(1))
check(frontmatter.fetch("name") == "branchproof", "Skill name must match its directory")
check(!frontmatter.fetch("description").empty?, "Skill needs a discovery description")
# OpenCode's dependency-free adapter reads these two plain scalars.
%w[name description].each do |field|
  scalar = skill.split("---", 3).fetch(1).lines.find { |line| line.start_with?("#{field}: ") }
  check(scalar && scalar.delete_prefix("#{field}: ").strip == frontmatter.fetch(field),
        "OpenCode requires plain single-line #{field} frontmatter")
end
skill.scan(/\]\((references\/[^)]+)\)/).flatten.each do |reference|
  check(File.file?(File.join(File.dirname(skill_path), reference)), "Missing reference: #{reference}")
end
Dir.glob(File.join(ROOT, "**/*.md")).each do |path|
  File.read(path).scan(/\]\(([^)]+)\)/).flatten.each do |target|
    next if target.start_with?("https://", "http://", "#")

    check(File.exist?(File.expand_path(target.split("#").first, File.dirname(path))),
          "Broken local link #{target} in #{path}")
  end
end
workflow = YAML.safe_load(File.read(File.join(ROOT, ".github/workflows/verify.yml")))
check(workflow.fetch("jobs").fetch("verify").fetch("steps").any?, "CI verification needs steps")

manifests = %w[.codex-plugin/plugin.json .claude-plugin/plugin.json].map do |path|
  JSON.parse(File.read(File.join(ROOT, path)))
end
check(manifests.map { |item| [item.fetch("name"), item.fetch("version")] }.uniq.length == 1,
      "Plugin identities disagree")
check(manifests.first.fetch("skills") == "./skills/", "Codex must discover the shared skill")
marketplace = JSON.parse(File.read(File.join(ROOT, ".claude-plugin/marketplace.json")))
entry = marketplace.fetch("plugins").find { |item| item.fetch("name") == manifests.first.fetch("name") }
check(entry && File.expand_path(entry.fetch("source"), ROOT) == ROOT, "Marketplace must resolve this package")

# Run the actual ESM adapter from a different CWD, as in a consumer project.
Dir.mktmpdir("branchproof-opencode-") do |directory|
  stdout, stderr, status = Open3.capture3("node", "--test", File.join(ROOT, "test/opencode-plugin.test.mjs"),
                                         chdir: directory)
  check(status.success?, "OpenCode API checks failed:\n#{stdout}\n#{stderr}")
  puts stdout

  # Verify the distributable, not just files available in this checkout.
  stdout, stderr, status = Open3.capture3("npm", "pack", ROOT, "--json", "--ignore-scripts", "--cache",
                                         File.join(directory, "npm-cache"), chdir: directory)
  check(status.success?, "OpenCode package creation failed:\n#{stderr}")
  package = JSON.parse(stdout).fetch(0)
  shipped = package.fetch("files").map { |item| item.fetch("path") }
  %w[package.json .opencode/plugins/branchproof.js skills/branchproof/SKILL.md
     skills/branchproof/references/reading-gaps.md skills/branchproof/references/supported-syntax.md].each do |path|
    check(shipped.include?(path), "OpenCode package is missing #{path}")
  end
end

gem_path = ENV["BRANCHPROOF_GEM_PATH"]
load_args = gem_path ? ["-I", File.join(File.expand_path(gem_path), "lib")] : []
activation = ENV["BRANCHPROOF_VERSION"] ? "gem 'branchproof', #{ENV.fetch('BRANCHPROOF_VERSION').inspect}; " : ""
runner = "#{activation}require 'branchproof'; exit Branchproof::CLI.new(stdout: $stdout, stderr: $stderr).call(ARGV)"
command = [RbConfig.ruby, *load_args, "-e", runner, "--"]
version_out, version_err, version_status = Open3.capture3(
  RbConfig.ruby, *load_args, "-e", "#{activation}require 'branchproof'; puts Branchproof::VERSION"
)
check(version_status.success?, version_err)
version = Gem::Version.new(version_out.strip)
check(Gem::Requirement.new(">= 0.12.1", "< 0.13").satisfied_by?(version), "Unsupported Branchproof #{version}")

# Every documented Branchproof option must exist in the installed CLI contract.
help, help_error, help_status = Open3.capture3(*command, "--help")
check(help_status.success?, help_error)
Dir.glob(File.join(ROOT, "{README.md,skills/**/*.md}")).each do |path|
  File.read(path).scan(/^\s*bundle exec branchproof (.+)$/).flatten.each do |line|
    line.scan(/--[a-z][a-z-]*/).each do |flag|
      check(help.include?(flag) || flag == "--help", "Unsupported documented flag #{flag} in #{path}")
    end
  end
end

def run_cli(command, directory, *args, expected: 0)
  stdout, stderr, status = Open3.capture3({ "MT_NO_PLUGINS" => "1" }, *command, *args, chdir: directory)
  check(status.exitstatus == expected, "#{args.inspect}: exit #{status.exitstatus}\n#{stderr}\n#{stdout}")
  stdout
end

Dir.mktmpdir("branchproof-skill-") do |directory|
  FileUtils.mkdir_p(File.join(directory, "lib"))
  FileUtils.mkdir_p(File.join(directory, "test"))
  source = File.join(directory, "lib/access.rb")
  File.write(source, <<~RUBY)
    module Access
      def self.allowed?(member, active)
        if member && active
          :allowed
        else
          :denied
        end
      end
    end
  RUBY
  source_bytes = File.binread(source)
  test_path = File.join(directory, "test/access_test.rb")
  initial_test = <<~RUBY
    require "minitest/autorun"
    require_relative "../lib/access"
    class AccessTest < Minitest::Test
      def test_allowed
        assert_equal :allowed, Access.allowed?(true, true)
      end
    end
  RUBY
  File.write(test_path, initial_test)
  selection = ["lib/**/*.rb", "--test", "test/**/*_test.rb", "--no-config", "--framework", "minitest"]
  doctor = JSON.parse(run_cli(command, directory, "doctor", *selection, "--format", "json"))
  check(doctor.fetch("status") == "ready", "Fixture doctor must be ready")
  blocked = JSON.parse(run_cli(command, directory, "doctor", "missing/*.rb", "--test", "missing/*_test.rb",
                               "--no-config", "--format", "json", expected: 2))
  check(blocked.fetch("status") == "blocked", "Empty selection must block")

  before = File.join(directory, "before.json")
  run_cli(command, directory, "analyze", *selection, "--format", "json", "--output", before)
  document = JSON.parse(File.read(before))
  check(document.dig("baseline", "status") == "PASSED", "Baseline tests must pass")
  summary = run_cli(command, directory, "report", before, "--view", "summary", "--top", "5")
  check(summary.include?("rules missing"), "Initial tests must leave a gap")
  tables = document.fetch("analysis").fetch("decisions").map { |decision| decision.fetch("decision_table") }
  missing_before = tables.sum { |table| table.fetch("missing_rules") }
  check(missing_before.positive?, "Fixture must begin with missing rules")

  File.write(test_path, initial_test.sub(/^end\n\z/, <<~RUBY))
      def test_inactive
        assert_equal :denied, Access.allowed?(true, false)
      end
      def test_non_member
        assert_equal :denied, Access.allowed?(false, true)
      end
    end
  RUBY
  after = File.join(directory, "after.json")
  run_cli(command, directory, "analyze", *selection, "--format", "json", "--output", after)
  closed = JSON.parse(File.read(after))
  missing_after = closed.fetch("analysis").fetch("decisions").sum { |decision| decision.fetch("decision_table").fetch("missing_rules") }
  check(missing_after.zero?, "Counterpart tests must close all fixture rules")
  final_summary = run_cli(command, directory, "report", after, "--view", "summary", "--top", "5")
  check(final_summary.include?("No missing coverage"), "MC/DC and rule gaps must close")
  check(File.binread(source) == source_bytes, "Closing gaps must not modify application code")

  # Changed-scope commands use a real base commit, including a tracked edit.
  run_cli(["git"], directory, "init")
  run_cli(["git"], directory, "add", "lib", "test")
  run_cli(["git"], directory, "-c", "user.name=Skill Test", "-c", "user.email=skill@example.invalid",
          "-c", "commit.gpgsign=false", "commit", "-m", "Create temporary fixture")
  File.write(source, source_bytes.sub("member && active", "active && member"))
  run_cli(command, directory, "analyze", *selection, "--changed-since", "HEAD", "--format", "json",
          "--output", File.join(directory, "changed.json"))
  changed = JSON.parse(File.read(File.join(directory, "changed.json")))
  check(changed.fetch("changed_scope"), "Changed branch command must capture scope")
end

puts "Verified plugin structure and find-gap/write-test/re-run workflow with Branchproof #{version}"
