# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"

RSpec.describe AgentJail::FFI::Setrlimit do
  before { skip "Not available on Windows" if RUBY_PLATFORM.match?(/mingw|mswin|cygwin/) }

  describe "RLimit struct" do
    it "has rlim_cur field" do
      rlimit = described_class::RLimit.new
      rlimit[:rlim_cur] = 1234
      expect(rlimit[:rlim_cur]).to eq(1234)
    end

    it "has rlim_max field" do
      rlimit = described_class::RLimit.new
      rlimit[:rlim_max] = 5678
      expect(rlimit[:rlim_max]).to eq(5678)
    end

    it "is 16 bytes (two uint64 fields)" do
      expect(described_class::RLimit.size).to eq(16)
    end
  end

  describe ".rlimit_as" do
    it "returns 9 on linux" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      expect(described_class.rlimit_as).to eq(9)
    end

    it "returns 5 on macOS" do
      stub_const("RUBY_PLATFORM", "arm64-darwin23")
      expect(described_class.rlimit_as).to eq(5)
    end
  end

  describe ".set_memory" do
    it "calls setrlimit with the address space resource and the correct byte count" do
      allow(described_class).to receive(:setrlimit).and_return(0)
      described_class.set_memory(256 * 1024 * 1024)
      expect(described_class).to have_received(:setrlimit) do |resource, rlimit|
        expect(resource).to eq(described_class.rlimit_as)
        expect(rlimit[:rlim_cur]).to eq(256 * 1024 * 1024)
        expect(rlimit[:rlim_max]).to eq(256 * 1024 * 1024)
      end
    end
  end

  describe ".set_cpu" do
    it "calls setrlimit with RLIMIT_CPU and the correct seconds" do
      allow(described_class).to receive(:setrlimit).and_return(0)
      described_class.set_cpu(10)
      expect(described_class).to have_received(:setrlimit) do |resource, rlimit|
        expect(resource).to eq(AgentJail::FFI::Setrlimit::RLIMIT_CPU)
        expect(rlimit[:rlim_cur]).to eq(10)
        expect(rlimit[:rlim_max]).to eq(10)
      end
    end
  end
end
