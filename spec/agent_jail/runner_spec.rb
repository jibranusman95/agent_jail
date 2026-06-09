# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"

RSpec.describe AgentJail::Runner do
  before { skip "fork not supported on this platform" unless fork_supported? }

  let(:base_opts) { { timeout: 5, memory_mb: 512 } }

  describe "return values" do
    it "returns an integer from the block" do
      result = described_class.new(base_opts) { 42 }.call
      expect(result).to eq(42)
    end

    it "returns a string from the block" do
      result = described_class.new(base_opts) { "hello" }.call
      expect(result).to eq("hello")
    end

    it "returns an array from the block" do
      result = described_class.new(base_opts) { [1, 2, 3] }.call
      expect(result).to eq([1, 2, 3])
    end

    it "returns a hash from the block" do
      result = described_class.new(base_opts) { { a: 1 } }.call
      expect(result).to eq({ a: 1 })
    end

    it "returns nil from the block" do
      result = described_class.new(base_opts) { nil }.call
      expect(result).to be_nil
    end

    it "returns a large string (> 100KB)" do
      big = "x" * 150_000
      result = described_class.new(base_opts) { big }.call
      expect(result.length).to eq(150_000)
    end
  end

  describe "exception propagation" do
    it "wraps RuntimeError from block as SandboxError" do
      expect do
        described_class.new(base_opts) { raise "boom" }.call
      end.to raise_error(AgentJail::SandboxError) do |e|
        expect(e.original_class).to eq("RuntimeError")
        expect(e.original_message).to eq("boom")
      end
    end

    it "wraps ArgumentError as SandboxError" do
      expect do
        described_class.new(base_opts) { raise ArgumentError, "bad arg" }.call
      end.to raise_error(AgentJail::SandboxError) do |e|
        expect(e.original_class).to eq("ArgumentError")
      end
    end

    it "includes original backtrace in SandboxError" do
      expect do
        described_class.new(base_opts) { raise "with trace" }.call
      end.to raise_error(AgentJail::SandboxError) do |e|
        expect(e.original_backtrace).not_to be_nil
        expect(e.original_backtrace).not_to be_empty
      end
    end

    it "raises FilesystemError when block raises Errno::EACCES" do
      expect do
        described_class.new(base_opts) { raise Errno::EACCES, "denied" }.call
      end.to raise_error(AgentJail::FilesystemError)
    end

    it "raises MemoryError when block raises NoMemoryError" do
      # Use a generous memory limit so the child can handle the exception
      # and write to the pipe. This tests error-class mapping, not enforcement.
      expect do
        described_class.new({ timeout: 5, memory_mb: 2048 }) { raise NoMemoryError, "oom" }.call
      end.to raise_error(AgentJail::MemoryError)
    end
  end

  describe "wall-clock timeout" do
    it "raises TimeoutError when block sleeps past timeout" do
      expect do
        described_class.new({ timeout: 1, memory_mb: 512 }) { sleep(10) }.call
      end.to raise_error(AgentJail::TimeoutError)
    end

    it "raises TimeoutError within roughly the timeout period" do
      start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      expect do
        described_class.new({ timeout: 1, memory_mb: 512 }) { sleep(30) }.call
      end.to raise_error(AgentJail::TimeoutError)
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
      expect(elapsed).to be < 5
    end
  end

  describe "parent process isolation" do
    it "does not modify parent process state when child raises" do
      before_val = $PROGRAM_NAME.dup
      expect do
        described_class.new(base_opts) { raise "error in child" }.call
      end.to raise_error(AgentJail::SandboxError)
      expect($PROGRAM_NAME).to eq(before_val)
    end

    it "does not modify parent global variables" do
      $test_agent_jail_var = "parent"
      expect do
        described_class.new(base_opts) do
          $test_agent_jail_var = "child"
          1
        end.call
      end.not_to raise_error
      expect($test_agent_jail_var).to eq("parent")
    end
  end

  describe "concurrent calls" do
    it "resolves independent runs without interfering" do
      results = []
      threads = [1, 2, 3].map do |n|
        Thread.new do
          results << described_class.new(base_opts) { n * 10 }.call
        end
      end
      threads.each(&:join)
      expect(results.sort).to eq([10, 20, 30])
    end
  end

  describe "options" do
    it "uses configured defaults when options are omitted" do
      AgentJail.configure do |c|
        c.default_timeout = 5
        c.default_memory_mb = 256
      end
      result = described_class.new({}) { 99 }.call
      expect(result).to eq(99)
    end
  end

  describe "#raise_from_signal (private)" do
    let(:runner) { described_class.new({ timeout: 5, cpu_timeout: 3, memory_mb: 512 }) { 1 } }

    def fake_status(signaled:, termsig: nil)
      instance_double(Process::Status, signaled?: signaled, termsig: termsig)
    end

    it "raises TimeoutError for SIGXCPU" do
      status = fake_status(signaled: true, termsig: Signal.list["XCPU"])
      expect { runner.send(:raise_from_signal, status) }
        .to raise_error(AgentJail::TimeoutError, /CPU time limit/)
    end

    it "raises MemoryError for SIGSEGV" do
      status = fake_status(signaled: true, termsig: Signal.list["SEGV"])
      expect { runner.send(:raise_from_signal, status) }
        .to raise_error(AgentJail::MemoryError, /SIGSEGV/)
    end

    it "raises TimeoutError for SIGKILL" do
      status = fake_status(signaled: true, termsig: Signal.list["KILL"])
      expect { runner.send(:raise_from_signal, status) }
        .to raise_error(AgentJail::TimeoutError, /wall-clock timeout/)
    end

    it "raises MemoryError for non-signaled non-zero exit" do
      status = fake_status(signaled: false)
      expect { runner.send(:raise_from_signal, status) }
        .to raise_error(AgentJail::MemoryError, /memory limit/)
    end
  end
end

RSpec.describe AgentJail do
  before { skip "fork not supported on this platform" unless fork_supported? }

  describe ".run" do
    it "runs a block and returns the result" do
      expect(described_class.run(timeout: 5) { 42 }).to eq(42)
    end

    it "raises ArgumentError without a block" do
      expect { described_class.run(timeout: 5) }.to raise_error(ArgumentError, /block required/)
    end

    context "when on unsupported platform" do
      before { allow(AgentJail::Platform).to receive(:fork_supported?).and_return(false) }

      it "runs block unsandboxed with :warn" do
        described_class.configure { |c| c.on_unsupported = :warn }
        expect { described_class.run { 1 } }.to output(/WARNING/).to_stderr
      end

      it "raises UnsupportedPlatformError with :raise" do
        described_class.configure { |c| c.on_unsupported = :raise }
        expect { described_class.run { 1 } }.to raise_error(AgentJail::UnsupportedPlatformError)
      end

      it "runs block silently with :ignore" do
        described_class.configure { |c| c.on_unsupported = :ignore }
        result = described_class.run { 42 }
        expect(result).to eq(42)
      end
    end
  end
end
