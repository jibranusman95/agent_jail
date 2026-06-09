# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"

RSpec.describe AgentJail::Restrictions::ResourceLimits do
  before { skip "Not available on Windows" if RUBY_PLATFORM.match?(/mingw|mswin|cygwin/) }

  describe "#apply" do
    it "calls set_memory with the correct byte count" do
      allow(AgentJail::FFI::Setrlimit).to receive(:set_memory)
      allow(AgentJail::FFI::Setrlimit).to receive(:set_cpu)

      described_class.new(memory_mb: 256, cpu_timeout: 10).apply

      expect(AgentJail::FFI::Setrlimit).to have_received(:set_memory).with(256 * 1024 * 1024)
    end

    it "calls set_cpu with the correct seconds" do
      allow(AgentJail::FFI::Setrlimit).to receive(:set_memory)
      allow(AgentJail::FFI::Setrlimit).to receive(:set_cpu)

      described_class.new(memory_mb: 512, cpu_timeout: 15).apply

      expect(AgentJail::FFI::Setrlimit).to have_received(:set_cpu).with(15)
    end
  end

  describe "memory enforcement (fork integration)", :fork do
    before { skip "fork not supported on this platform" unless fork_supported? }

    it "kills child when block exceeds memory limit" do
      # Allocate slightly more than the limit
      expect do
        AgentJail.run(timeout: 5, memory_mb: 50) do
          # Keep allocating in a loop until killed
          data = []
          loop { data << ("x" * 10_000_000) }
        end
      end.to raise_error(AgentJail::MemoryError)
    end
  end
end
