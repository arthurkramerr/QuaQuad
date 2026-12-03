import Foundation
import CoreAudio
import AVFoundation
import Observation

@MainActor
@Observable
final class CoreAudioMonitor {
    private(set) var audioDeviceID: AudioDeviceID? = nil
    private(set) var audioDeviceName: String? = nil
    private(set) var sampleRate: Double = 0
    private(set) var inputChannels: Int = 0
    private(set) var isMeterRunning: Bool = false
    private(set) var inputLevel: Float = 0 // 0.0 ... 1.0
    private(set) var meterError: String? = nil

    private var audioEngine: AVAudioEngine?

    init() {
        refreshCoreAudioInfo()
    }

    func refreshCoreAudioInfo() {
        var propAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &propAddr, 0, nil, &dataSize) == noErr else {
            clearDeviceInfo()
            return
        }

        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var devices = [AudioDeviceID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propAddr, 0, nil, &dataSize, &devices) == noErr else {
            clearDeviceInfo()
            return
        }

        for dev in devices {
            if let name = getDeviceName(dev), name.localizedCaseInsensitiveContains("QuadCast"),
               getInputChannelCount(dev) > 0 {
                audioDeviceID = dev
                audioDeviceName = name
                sampleRate = getSampleRate(dev)
                inputChannels = getInputChannelCount(dev)
                return
            }
        }
        clearDeviceInfo()
    }

    // MARK: - CoreAudio UAC Input Gain & Mute (usado na 1ª Geração: QuadCast 1 & QuadCast S)

    func readInputGainPercent() -> Int? {
        guard let dev = audioDeviceID else { return nil }
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeInput,
                mElement: element
            )
            if AudioObjectHasProperty(dev, &addr) {
                var scalar: Float32 = 0
                var size = UInt32(MemoryLayout<Float32>.size)
                if AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &scalar) == noErr {
                    return min(max(Int((scalar * 100.0).rounded()), 0), 100)
                }
            }
        }
        return nil
    }

    @discardableResult
    func setInputGainPercent(_ percent: Int) -> Bool {
        guard let dev = audioDeviceID else { return false }
        var scalar = Float32(min(max(percent, 0), 100)) / 100.0
        var applied = false
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1, 2] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeInput,
                mElement: element
            )
            var isSettable: DarwinBoolean = false
            if AudioObjectHasProperty(dev, &addr),
               AudioObjectIsPropertySettable(dev, &addr, &isSettable) == noErr,
               isSettable.boolValue {
                let status = AudioObjectSetPropertyData(dev, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &scalar)
                if status == noErr { applied = true }
            }
        }
        return applied
    }

    func readInputMute() -> Bool? {
        guard let dev = audioDeviceID else { return nil }
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeInput,
                mElement: element
            )
            if AudioObjectHasProperty(dev, &addr) {
                var muted: UInt32 = 0
                var size = UInt32(MemoryLayout<UInt32>.size)
                if AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &muted) == noErr {
                    return muted != 0
                }
            }
        }
        return nil
    }

    @discardableResult
    func setInputMute(_ muted: Bool) -> Bool {
        guard let dev = audioDeviceID else { return false }
        var val: UInt32 = muted ? 1 : 0
        var applied = false
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1, 2] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeInput,
                mElement: element
            )
            var isSettable: DarwinBoolean = false
            if AudioObjectHasProperty(dev, &addr),
               AudioObjectIsPropertySettable(dev, &addr, &isSettable) == noErr,
               isSettable.boolValue {
                let status = AudioObjectSetPropertyData(dev, &addr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &val)
                if status == noErr { applied = true }
            }
        }
        return applied
    }

    func toggleLevelMeter() {
        if isMeterRunning {
            stopLevelMeter()
        } else {
            Task {
                await startLevelMeter()
            }
        }
    }

    func startLevelMeter() async {
        meterError = nil
        let granted = await AVCaptureDevice.requestAccess(for: .audio)
        guard granted else {
            meterError = "Permissão de microfone negada nas Configurações do Sistema."
            return
        }

        stopLevelMeter()
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        guard format.channelCount > 0 else {
            meterError = "Nenhuma entrada de áudio ativa disponível."
            return
        }

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let frames = Int(buffer.frameLength)
            guard frames > 0 else { return }

            var sum: Float = 0
            for i in 0..<frames {
                let s = channelData[i]
                sum += s * s
            }
            let rms = sqrt(sum / Float(frames))
            let db = 20 * log10(max(rms, 1e-6))
            let normalized = max(0, min(1, (db + 55) / 55))

            Task { @MainActor [weak self] in
                self?.inputLevel = normalized
            }
        }

        do {
            try engine.start()
            audioEngine = engine
            isMeterRunning = true
        } catch {
            meterError = "Não foi possível iniciar o medidor: \(error.localizedDescription)"
            stopLevelMeter()
        }
    }

    func stopLevelMeter() {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        isMeterRunning = false
        inputLevel = 0
    }

    // MARK: - CoreAudio Property Readers

    private func clearDeviceInfo() {
        audioDeviceID = nil
        audioDeviceName = nil
        sampleRate = 0
        inputChannels = 0
    }

    private func getDeviceName(_ deviceID: AudioDeviceID) -> String? {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceNameCFString,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var cfName: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &cfName) == noErr else {
            return nil
        }
        return cfName?.takeRetainedValue() as String?
    }

    private func getSampleRate(_ deviceID: AudioDeviceID) -> Double {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var sr: Float64 = 0
        var size = UInt32(MemoryLayout<Float64>.size)
        guard AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &sr) == noErr else {
            return 0
        }
        return sr
    }

    private func getInputChannelCount(_ deviceID: AudioDeviceID) -> Int {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(deviceID, &addr, 0, nil, &size) == noErr, size > 0 else {
            return 0
        }
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        let abl = raw.bindMemory(to: AudioBufferList.self, capacity: 1)
        guard AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, abl) == noErr else {
            return 0
        }
        let buffers = UnsafeMutableAudioBufferListPointer(abl)
        return buffers.reduce(0) { $0 + Int($1.mNumberChannels) }
    }
}
