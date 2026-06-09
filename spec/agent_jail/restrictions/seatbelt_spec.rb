# frozen_string_literal: true

require "spec_helper"
require "support/platform_helpers"

RSpec.describe AgentJail::Restrictions::Seatbelt do
  describe "SYSTEM_READ_PATHS" do
    it "includes /usr" do
      expect(described_class::SYSTEM_READ_PATHS).to include("/usr")
    end

    it "includes /dev" do
      expect(described_class::SYSTEM_READ_PATHS).to include("/dev")
    end

    it "includes /System" do
      expect(described_class::SYSTEM_READ_PATHS).to include("/System")
    end
  end

  describe "#build_profile" do
    subject(:restriction) { described_class.new(fs_allow: ["/app/tmp"], fs_read_allow: ["/app/config"]) }

    let(:profile) { restriction.send(:build_profile) }

    it "starts with (version 1)" do
      expect(profile).to start_with("(version 1)")
    end

    it "includes (deny default)" do
      expect(profile).to include("(deny default)")
    end

    it "includes allow file-read* for fs_read_allow paths" do
      expect(profile).to include('(allow file-read* (subpath "/app/config"))')
    end

    it "includes allow file-read-write* for fs_allow paths" do
      expect(profile).to include('(allow file-read-write* (subpath "/app/tmp"))')
    end

    it "includes allow for system paths" do
      expect(profile).to include('(allow file-read* (subpath "/usr"))')
    end

    it "includes process-exec*" do
      expect(profile).to include("(allow process-exec*)")
    end

    it "includes mach*" do
      expect(profile).to include("(allow mach*)")
    end

    it "works with no fs_allow or fs_read_allow" do
      profile = described_class.new(fs_allow: [], fs_read_allow: []).send(:build_profile)
      expect(profile).to include("(deny default)")
      expect(profile).not_to include("file-read-write")
    end
  end

  describe "#apply" do
    context "when AVAILABLE is false" do
      it "is a no-op" do
        stub_const("AgentJail::FFI::Seatbelt::AVAILABLE", false)
        restriction = described_class.new(fs_allow: [], fs_read_allow: [])
        expect { restriction.apply }.not_to raise_error
      end
    end

    context "when AVAILABLE is true (mocked)" do
      before do
        stub_const("AgentJail::FFI::Seatbelt::AVAILABLE", true)
        allow(AgentJail::FFI::Seatbelt).to receive(:sandbox_init).and_return(0)
      end

      it "calls sandbox_init with the generated profile" do
        restriction = described_class.new(fs_allow: ["/app/tmp"], fs_read_allow: [])
        errbuf = instance_double(FFI::MemoryPointer)
        allow(FFI::MemoryPointer).to receive(:new).with(:pointer).and_return(errbuf)
        allow(errbuf).to receive(:read_pointer)
        expect { restriction.apply }.not_to raise_error
        expect(AgentJail::FFI::Seatbelt).to have_received(:sandbox_init)
      end

      it "raises when sandbox_init returns non-zero (null error ptr)" do
        allow(AgentJail::FFI::Seatbelt).to receive(:sandbox_init).and_return(-1)
        errbuf = instance_double(FFI::MemoryPointer)
        err_ptr = instance_double(FFI::Pointer, null?: true)
        allow(FFI::MemoryPointer).to receive(:new).with(:pointer).and_return(errbuf)
        allow(errbuf).to receive(:read_pointer).and_return(err_ptr)
        restriction = described_class.new(fs_allow: [], fs_read_allow: [])
        expect { restriction.apply }.to raise_error(RuntimeError, /sandbox_init failed/)
      end

      it "frees error buffer and raises when sandbox_init returns non-null error" do
        allow(AgentJail::FFI::Seatbelt).to receive(:sandbox_init).and_return(-1)
        errbuf = instance_double(FFI::MemoryPointer)
        err_ptr = instance_double(FFI::Pointer, null?: false)
        allow(err_ptr).to receive(:read_string).and_return("permission denied")
        allow(AgentJail::FFI::Seatbelt).to receive(:sandbox_free_error).with(err_ptr)
        allow(FFI::MemoryPointer).to receive(:new).with(:pointer).and_return(errbuf)
        allow(errbuf).to receive(:read_pointer).and_return(err_ptr)
        restriction = described_class.new(fs_allow: [], fs_read_allow: [])
        expect { restriction.apply }.to raise_error(RuntimeError, /permission denied/)
        expect(AgentJail::FFI::Seatbelt).to have_received(:sandbox_free_error).with(err_ptr)
      end
    end
  end

  describe "filesystem access enforcement (fork integration)", :fork do
    before do
      skip "macOS only" unless macos?
      skip "fork not supported on this platform" unless fork_supported?
      skip "sandbox_init not available" unless AgentJail::FFI::Seatbelt::AVAILABLE
    end

    it "allows reading from an explicitly allowed path" do
      require "tmpdir"
      Dir.mktmpdir do |tmpdir|
        test_file = File.join(tmpdir, "test.txt")
        File.write(test_file, "mac content")

        result = AgentJail.run(timeout: 5, memory_mb: 512, fs_allow: [tmpdir]) do
          File.read(test_file)
        end

        expect(result).to eq("mac content")
      end
    end
  end
end
