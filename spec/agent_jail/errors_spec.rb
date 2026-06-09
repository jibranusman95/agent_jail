# frozen_string_literal: true

require "spec_helper"

RSpec.describe AgentJail do
  describe "exception hierarchy" do
    it "Error is a StandardError" do
      expect(AgentJail::Error.ancestors).to include(StandardError)
    end

    it "TimeoutError is an Error" do
      expect(AgentJail::TimeoutError.ancestors).to include(AgentJail::Error)
    end

    it "MemoryError is an Error" do
      expect(AgentJail::MemoryError.ancestors).to include(AgentJail::Error)
    end

    it "FilesystemError is an Error" do
      expect(AgentJail::FilesystemError.ancestors).to include(AgentJail::Error)
    end

    it "UnsupportedPlatformError is an Error" do
      expect(AgentJail::UnsupportedPlatformError.ancestors).to include(AgentJail::Error)
    end

    it "SandboxError is an Error" do
      expect(AgentJail::SandboxError.ancestors).to include(AgentJail::Error)
    end
  end
end

RSpec.describe AgentJail::SandboxError do
  subject(:error) do
    described_class.new(
      original_class: "RuntimeError",
      original_message: "something went wrong",
      original_backtrace: ["file.rb:10:in `foo'"]
    )
  end

  it "stores original_class" do
    expect(error.original_class).to eq("RuntimeError")
  end

  it "stores original_message" do
    expect(error.original_message).to eq("something went wrong")
  end

  it "stores original_backtrace" do
    expect(error.original_backtrace).to eq(["file.rb:10:in `foo'"])
  end

  it "includes class and message in #message" do
    expect(error.message).to eq("RuntimeError: something went wrong")
  end

  it "is rescuable as AgentJail::Error" do
    expect { raise error }.to raise_error(AgentJail::Error)
  end

  it "is rescuable as StandardError" do
    expect { raise error }.to raise_error(StandardError)
  end
end
