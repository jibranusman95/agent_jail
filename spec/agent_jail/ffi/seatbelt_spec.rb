# frozen_string_literal: true

require "spec_helper"

RSpec.describe AgentJail::FFI::Seatbelt do
  describe "AVAILABLE" do
    it "is a boolean" do
      expect(described_class::AVAILABLE).to be(true).or be(false)
    end

    it "is false on Linux" do
      skip "Linux only" unless RUBY_PLATFORM.include?("linux")
      expect(described_class::AVAILABLE).to be(false)
    end

    it "is true on macOS when libsandbox is present" do
      skip "macOS only" unless RUBY_PLATFORM.include?("darwin")
      # libsandbox.1.dylib is present on all macOS versions we support
      expect(described_class::AVAILABLE).to be(true)
    end
  end
end
