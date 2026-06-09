# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"

RSpec.describe AgentJail::Child do
  describe "#apply_filesystem_restrictions (private)" do
    it "is a no-op on platforms where neither Landlock nor macOS sandbox is available" do
      allow(AgentJail::Platform).to receive_messages(landlock_supported?: false, macos?: false)
      child = described_class.new(
        write: StringIO.new, cpu_timeout: 5, memory_mb: 512,
        fs_allow: [], fs_read_allow: [], block: -> { 1 }
      )
      expect { child.send(:apply_filesystem_restrictions) }.not_to raise_error
    end
  end

  describe "#run" do
    before { skip "fork not supported on this platform" unless fork_supported? }

    def run_child(memory_mb: 512, cpu_timeout: 5, fs_allow: [], fs_read_allow: [], &block)
      read, write = IO.pipe
      fork do
        read.close
        child = AgentJail::Child.new(
          write: write,
          cpu_timeout: cpu_timeout,
          memory_mb: memory_mb,
          fs_allow: fs_allow,
          fs_read_allow: fs_read_allow,
          block: block
        )
        child.run
        exit!(0)
      end
      write.close
      raw = read.read
      read.close
      Process.wait
      raw
    end

    it "writes a success result to the pipe" do
      raw = run_child { "child result" }
      result = AgentJail::Pipe.read_result(raw)
      expect(result[:status]).to eq(:ok)
      expect(result[:value]).to eq("child result")
    end

    it "writes an error result when block raises" do
      raw = run_child { raise "child error" }
      result = AgentJail::Pipe.read_result(raw)
      expect(result[:status]).to eq(:error)
      expect(result[:class]).to eq("RuntimeError")
      expect(result[:message]).to eq("child error")
    end

    it "closes the write pipe after running" do
      read, write = IO.pipe
      fork do
        read.close
        described_class.new(
          write: write,
          cpu_timeout: 5,
          memory_mb: 512,
          fs_allow: [],
          fs_read_allow: [],
          block: -> { 1 }
        ).run
        exit!(0)
      end
      write.close
      # read.read returns when write end is closed by child
      raw = read.read
      read.close
      Process.wait
      expect(AgentJail::Pipe.read_result(raw)[:status]).to eq(:ok)
    end
  end
end
