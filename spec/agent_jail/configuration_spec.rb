# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"

RSpec.describe AgentJail::Configuration do
  subject(:config) { described_class.new }

  describe "defaults" do
    it "sets default_timeout to 30" do
      expect(config.default_timeout).to eq(30)
    end

    it "sets default_memory_mb to 512" do
      expect(config.default_memory_mb).to eq(512)
    end

    it "sets default_fs_allow to empty array" do
      expect(config.default_fs_allow).to eq([])
    end

    it "sets on_unsupported to :warn" do
      expect(config.on_unsupported).to eq(:warn)
    end
  end

  describe "attribute writers" do
    it "allows setting default_timeout" do
      config.default_timeout = 10
      expect(config.default_timeout).to eq(10)
    end

    it "allows setting default_memory_mb" do
      config.default_memory_mb = 256
      expect(config.default_memory_mb).to eq(256)
    end

    it "allows setting default_fs_allow" do
      config.default_fs_allow = ["/app/tmp"]
      expect(config.default_fs_allow).to eq(["/app/tmp"])
    end

    it "allows setting on_unsupported" do
      config.on_unsupported = :raise
      expect(config.on_unsupported).to eq(:raise)
    end
  end

  describe "#validate!" do
    it "passes for :warn" do
      config.on_unsupported = :warn
      expect { config.validate! }.not_to raise_error
    end

    it "passes for :raise" do
      config.on_unsupported = :raise
      expect { config.validate! }.not_to raise_error
    end

    it "passes for :ignore" do
      config.on_unsupported = :ignore
      expect { config.validate! }.not_to raise_error
    end

    it "raises ArgumentError for unknown values" do
      config.on_unsupported = :explode
      expect { config.validate! }.to raise_error(ArgumentError, /on_unsupported/)
    end
  end
end

RSpec.describe AgentJail do
  describe ".configure" do
    it "yields the configuration object" do
      described_class.configure do |c|
        expect(c).to be_a(AgentJail::Configuration)
        c.default_timeout = 15
      end
      expect(described_class.configuration.default_timeout).to eq(15)
    end

    it "raises on invalid configuration" do
      expect do
        described_class.configure { |c| c.on_unsupported = :bad }
      end.to raise_error(ArgumentError)
    end
  end

  describe ".configuration" do
    it "returns the same object on repeated calls" do
      expect(described_class.configuration).to be(described_class.configuration)
    end
  end

  describe ".reset!" do
    it "clears the configuration" do
      described_class.configure { |c| c.default_timeout = 99 }
      described_class.reset!
      expect(described_class.configuration.default_timeout).to eq(30)
    end
  end
end
