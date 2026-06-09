# frozen_string_literal: true

require "spec_helper"

RSpec.describe AgentJail::Platform do
  describe ".linux?" do
    it "returns true when RUBY_PLATFORM includes linux" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      expect(described_class.linux?).to be(true)
    end

    it "returns false for darwin" do
      stub_const("RUBY_PLATFORM", "arm64-darwin23")
      expect(described_class.linux?).to be(false)
    end
  end

  describe ".macos?" do
    it "returns true when RUBY_PLATFORM includes darwin" do
      stub_const("RUBY_PLATFORM", "arm64-darwin23")
      expect(described_class.macos?).to be(true)
    end

    it "returns false for linux" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      expect(described_class.macos?).to be(false)
    end
  end

  describe ".windows?" do
    it "returns true for mingw" do
      stub_const("RUBY_PLATFORM", "x64-mingw32")
      expect(described_class.windows?).to be(true)
    end

    it "returns true for mswin" do
      stub_const("RUBY_PLATFORM", "x64-mswin64")
      expect(described_class.windows?).to be(true)
    end

    it "returns true for cygwin" do
      stub_const("RUBY_PLATFORM", "x86_64-cygwin")
      expect(described_class.windows?).to be(true)
    end

    it "returns false for linux" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      expect(described_class.windows?).to be(false)
    end
  end

  describe ".fork_supported?" do
    it "returns true on linux" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      expect(described_class.fork_supported?).to be(true)
    end

    it "returns true on macos" do
      stub_const("RUBY_PLATFORM", "arm64-darwin23")
      expect(described_class.fork_supported?).to be(true)
    end

    it "returns false on windows" do
      stub_const("RUBY_PLATFORM", "x64-mingw32")
      expect(described_class.fork_supported?).to be(false)
    end
  end

  describe ".landlock_supported?" do
    it "returns false on non-linux" do
      stub_const("RUBY_PLATFORM", "arm64-darwin23")
      expect(described_class.landlock_supported?).to be(false)
    end

    it "returns true on linux >= 5.13" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      allow(described_class).to receive(:kernel_version).and_return(Gem::Version.new("5.15"))
      expect(described_class.landlock_supported?).to be(true)
    end

    it "returns false on linux < 5.13" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      allow(described_class).to receive(:kernel_version).and_return(Gem::Version.new("5.10"))
      expect(described_class.landlock_supported?).to be(false)
    end

    it "returns false on exactly linux 5.13" do
      stub_const("RUBY_PLATFORM", "x86_64-linux")
      allow(described_class).to receive(:kernel_version).and_return(Gem::Version.new("5.13"))
      expect(described_class.landlock_supported?).to be(true)
    end
  end

  describe ".kernel_version" do
    it "returns 0.0 on non-linux" do
      stub_const("RUBY_PLATFORM", "arm64-darwin23")
      expect(described_class.kernel_version).to eq(Gem::Version.new("0.0"))
    end

    context "when on linux" do
      before { stub_const("RUBY_PLATFORM", "x86_64-linux") }

      it "parses version from /proc/version" do
        allow(File).to receive(:read).with("/proc/version").and_return(
          "Linux version 5.15.0-105-generic (buildd@lcy02-amd64-006) ..."
        )
        expect(described_class.kernel_version).to eq(Gem::Version.new("5.15"))
      end

      it "returns 0.0 when /proc/version is unreadable" do
        allow(File).to receive(:read).with("/proc/version").and_raise(Errno::ENOENT)
        expect(described_class.kernel_version).to eq(Gem::Version.new("0.0"))
      end

      it "returns 0.0 when /proc/version has unexpected format" do
        allow(File).to receive(:read).with("/proc/version").and_return("unexpected content")
        expect(described_class.kernel_version).to eq(Gem::Version.new("0.0"))
      end
    end
  end
end
