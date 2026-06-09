# frozen_string_literal: true

require "spec_helper"

RSpec.describe AgentJail::Pipe do
  # Write in a background thread to avoid blocking on large payloads.
  # Linux pipe buffers are 64KB; writing > 64KB without a concurrent reader deadlocks.
  def roundtrip_via_pipe
    read, write = IO.pipe
    writer = Thread.new do
      yield write
      write.close
    end
    raw = read.read
    read.close
    writer.join
    raw
  end

  describe ".write_result / .read_result" do
    it "round-trips a scalar value" do
      raw = roundtrip_via_pipe { |w| described_class.write_result(w, 42) }
      result = described_class.read_result(raw)
      expect(result).to eq({ status: :ok, value: 42 })
    end

    it "round-trips a string" do
      raw = roundtrip_via_pipe { |w| described_class.write_result(w, "hello world") }
      result = described_class.read_result(raw)
      expect(result[:value]).to eq("hello world")
    end

    it "round-trips an array" do
      raw = roundtrip_via_pipe { |w| described_class.write_result(w, [1, 2, 3]) }
      result = described_class.read_result(raw)
      expect(result[:value]).to eq([1, 2, 3])
    end

    it "round-trips a hash" do
      raw = roundtrip_via_pipe { |w| described_class.write_result(w, { a: 1, b: 2 }) }
      result = described_class.read_result(raw)
      expect(result[:value]).to eq({ a: 1, b: 2 })
    end

    it "round-trips nil" do
      raw = roundtrip_via_pipe { |w| described_class.write_result(w, nil) }
      result = described_class.read_result(raw)
      expect(result[:status]).to eq(:ok)
      expect(result[:value]).to be_nil
    end

    it "round-trips a large string (> 1MB)" do
      big = "x" * (1024 * 1024)
      raw = roundtrip_via_pipe { |w| described_class.write_result(w, big) }
      result = described_class.read_result(raw)
      expect(result[:value].length).to eq(1024 * 1024)
    end
  end

  describe ".write_error / .read_result" do
    it "round-trips an exception" do
      err = RuntimeError.new("something failed")
      err.set_backtrace(["file.rb:1:in `foo'"])

      raw = roundtrip_via_pipe { |w| described_class.write_error(w, err) }
      result = described_class.read_result(raw)

      expect(result[:status]).to eq(:error)
      expect(result[:class]).to eq("RuntimeError")
      expect(result[:message]).to eq("something failed")
      expect(result[:backtrace]).to eq(["file.rb:1:in `foo'"])
    end

    it "stores exception class name as a string" do
      err = ArgumentError.new("bad arg")
      raw = roundtrip_via_pipe { |w| described_class.write_error(w, err) }
      result = described_class.read_result(raw)
      expect(result[:class]).to eq("ArgumentError")
    end

    it "handles exceptions with nil backtrace" do
      err = RuntimeError.new("no backtrace")
      raw = roundtrip_via_pipe { |w| described_class.write_error(w, err) }
      result = described_class.read_result(raw)
      expect(result[:backtrace]).to be_nil
    end
  end

  describe ".read_result" do
    it "returns nil for empty raw bytes" do
      expect(described_class.read_result("")).to be_nil
    end

    it "returns nil for nil raw" do
      expect(described_class.read_result(nil)).to be_nil
    end
  end
end
