# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"
require "tmpdir"

RSpec.describe AgentJail::Restrictions::Landlock do
  before { skip "Linux kernel >= 5.13 required" unless landlock_supported? }

  describe "SYSTEM_READ_PATHS" do
    it "includes /usr" do
      expect(described_class::SYSTEM_READ_PATHS).to include("/usr")
    end

    it "includes /proc" do
      expect(described_class::SYSTEM_READ_PATHS).to include("/proc")
    end

    it "includes /dev" do
      expect(described_class::SYSTEM_READ_PATHS).to include("/dev")
    end
  end

  describe "filesystem access enforcement (fork integration)", :fork do
    before { skip "fork not supported on this platform" unless fork_supported? }

    it "allows reading from an explicitly allowed path" do
      Dir.mktmpdir do |tmpdir|
        test_file = File.join(tmpdir, "test.txt")
        File.write(test_file, "hello from allowed path")

        result = AgentJail.run(timeout: 5, memory_mb: 512, fs_allow: [tmpdir]) do
          File.read(test_file)
        end

        expect(result).to eq("hello from allowed path")
      end
    end

    it "allows writing to an explicitly allowed path" do
      Dir.mktmpdir do |tmpdir|
        test_file = File.join(tmpdir, "out.txt")

        AgentJail.run(timeout: 5, memory_mb: 512, fs_allow: [tmpdir]) do
          File.write(test_file, "written in sandbox")
        end

        expect(File.read(test_file)).to eq("written in sandbox")
      end
    end

    it "raises FilesystemError when accessing a path outside fs_allow" do
      Dir.mktmpdir do |allowed|
        Dir.mktmpdir do |disallowed|
          secret = File.join(disallowed, "secret.txt")
          File.write(secret, "secret")

          # Use a generous memory_mb so the child can Marshal the Errno::EACCES
          # error to the pipe. This test verifies filesystem restrictions, not memory limits.
          expect do
            AgentJail.run(timeout: 5, memory_mb: 2048, fs_allow: [allowed]) do
              File.read(secret)
            end
          end.to raise_error(AgentJail::FilesystemError)
        end
      end
    end

    it "allows read-only access to paths in fs_read_allow" do
      Dir.mktmpdir do |tmpdir|
        test_file = File.join(tmpdir, "config.txt")
        File.write(test_file, "config content")

        result = AgentJail.run(timeout: 5, memory_mb: 512, fs_read_allow: [tmpdir]) do
          File.read(test_file)
        end

        expect(result).to eq("config content")
      end
    end

    it "allows reading /dev/null (implicitly allowed system path)" do
      result = AgentJail.run(timeout: 5, memory_mb: 512) do
        File.read(File::NULL)
      end
      expect(result).to eq("")
    end
  end
end
