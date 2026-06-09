# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"

RSpec.describe AgentJail::FFI::Landlock do
  before { skip "Linux only" unless linux? }

  describe "constants" do
    it "defines SYS_LANDLOCK_CREATE_RULESET as 444" do
      expect(described_class::SYS_LANDLOCK_CREATE_RULESET).to eq(444)
    end

    it "defines SYS_LANDLOCK_ADD_RULE as 445" do
      expect(described_class::SYS_LANDLOCK_ADD_RULE).to eq(445)
    end

    it "defines SYS_LANDLOCK_RESTRICT_SELF as 446" do
      expect(described_class::SYS_LANDLOCK_RESTRICT_SELF).to eq(446)
    end

    it "defines PR_SET_NO_NEW_PRIVS as 38" do
      expect(described_class::PR_SET_NO_NEW_PRIVS).to eq(38)
    end

    it "defines RULE_PATH_BENEATH as 1" do
      expect(described_class::RULE_PATH_BENEATH).to eq(1)
    end
  end

  describe "RulesetAttr struct" do
    it "has handled_access_fs field" do
      attr = described_class::RulesetAttr.new
      attr[:handled_access_fs] = 0xFF
      expect(attr[:handled_access_fs]).to eq(0xFF)
    end

    it "is 8 bytes (one uint64)" do
      expect(described_class::RulesetAttr.size).to eq(8)
    end
  end

  describe "PathBeneathAttr struct" do
    it "has allowed_access field" do
      attr = described_class::PathBeneathAttr.new
      attr[:allowed_access] = 0xAB
      expect(attr[:allowed_access]).to eq(0xAB)
    end

    it "has parent_fd field" do
      attr = described_class::PathBeneathAttr.new
      attr[:parent_fd] = 7
      expect(attr[:parent_fd]).to eq(7)
    end

    it "is 12 bytes (packed: uint64 + int32)" do
      expect(described_class::PathBeneathAttr.size).to eq(12)
    end
  end

  describe "ACCESS_FS access rights" do
    it "ALL_ACCESS_FS includes READ_FILE" do
      expect(described_class::ALL_ACCESS_FS & described_class::ACCESS_FS_READ_FILE).not_to eq(0)
    end

    it "ALL_ACCESS_FS includes WRITE_FILE" do
      expect(described_class::ALL_ACCESS_FS & described_class::ACCESS_FS_WRITE_FILE).not_to eq(0)
    end

    it "ACCESS_FS_READ_ONLY does not include WRITE_FILE" do
      expect(described_class::ACCESS_FS_READ_ONLY & described_class::ACCESS_FS_WRITE_FILE).to eq(0)
    end

    it "ACCESS_FS_READ_WRITE includes WRITE_FILE" do
      expect(described_class::ACCESS_FS_READ_WRITE & described_class::ACCESS_FS_WRITE_FILE).not_to eq(0)
    end
  end
end
