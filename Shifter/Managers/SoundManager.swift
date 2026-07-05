//
//  SoundManager.swift
//  Shifter
//

import AVFoundation
import AudioToolbox

class SoundManager {
    static let shared = SoundManager()
    
    private var audioEngine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var eqNode: AVAudioUnitEQ?
    private var isEngineRunning = false
    
    // Thread safety synchronization lock
    private let threadLock = NSLock()
    private var _rpm: Double = 1000.0
    private var _isGasPressed: Bool = false
    
    // Thread-safe computed properties
    private var rpm: Double {
        get {
            threadLock.lock()
            defer { threadLock.unlock() }
            return _rpm
        }
        set {
            threadLock.lock()
            defer { threadLock.unlock() }
            _rpm = newValue
        }
    }
    
    private var isGasPressed: Bool {
        get {
            threadLock.lock()
            defer { threadLock.unlock() }
            return _isGasPressed
        }
        set {
            threadLock.lock()
            defer { threadLock.unlock() }
            _isGasPressed = newValue
        }
    }
    
    var isMuted: Bool = false
    private var renderedRPM: Double = 1000.0
    private var muteVolume: Float = 1.0
    
    private var phase: Float = 0.0
    private var sampleRate: Double = 44100.0
    
    enum EngineSoundProfile {
        case v8
        case v10
        case v12
    }
    
    private var activeProfile: EngineSoundProfile = .v10

    // Grind sound parameters
    private var grindPhase: Float = 0.0
    private var isGrinding: Bool = false
    
    // Advanced Realism parameters
    private var boostLevel: Double = 0.0
    private var isLugging: Bool = false
    private var bovEnvelope: Float = 0.0
    private var turboPhase: Float = 0.0
    private var luggingPhase: Float = 0.0
    private var flutterPhase: Float = 0.0
    private var isCranking: Bool = false
    private var starterPhase: Float = 0.0
    private var solenoidEnvelope: Float = 0.0
    private var overrunEnvelope: Float = 0.0
    private var popEnvelope: Float = 0.0
    private var popPhase: Float = 0.0
    
    private init() {
        setupAudioEngine()
    }
    
    private func setupAudioEngine() {
        let engine = AVAudioEngine()
        self.audioEngine = engine
        
        let mainMixer = engine.mainMixerNode
        let format = mainMixer.outputFormat(forBus: 0)
        self.sampleRate = format.sampleRate
        
        // Configure Equalizer node (2 bands)
        let eqNode = AVAudioUnitEQ(numberOfBands: 2)
        self.eqNode = eqNode
        
        // Band 0: Low-pass filter to shapeknob knalpot tones
        let lowpass = eqNode.bands[0]
        lowpass.filterType = .lowPass
        lowpass.frequency = 1000.0 // Default cutoff
        lowpass.bypass = false
        
        // Band 1: Parametric Bass boost for booming/rumbling effect
        let bassBoost = eqNode.bands[1]
        bassBoost.filterType = .parametric
        bassBoost.frequency = 90.0 // Hz (deep bass resonance)
        bassBoost.bandwidth = 1.2 // octaves
        bassBoost.gain = 12.0 // +12 dB boost!
        bassBoost.bypass = false
        
        // Dynamic oscillator node using AVAudioSourceNode
        let sourceNode = AVAudioSourceNode { [weak self] (_, _, frameCount, audioBufferList) -> OSStatus in
            guard let self = self else { return noErr }
            
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard abl.count > 0, abl[0].mData != nil else { return noErr }
            
            // Smoothly slide renderedRPM towards target self.rpm (Portamento / Pitch Smoothing)
            self.renderedRPM += (self.rpm - self.renderedRPM) * 0.15
            
            // Calculate base frequency and phase step depending on the active engine profile (deep tone pitch ratios)
            let baseFreq: Float
            switch self.activeProfile {
            case .v8:
                // V8 ignition frequency: RPM / 32.0 (deep bass rumble)
                baseFreq = Float(self.renderedRPM / 32.0)
            case .v10:
                // V10 ignition frequency: RPM / 24.0 (deep screamer)
                baseFreq = Float(self.renderedRPM / 24.0)
            case .v12:
                // V12 ignition frequency: RPM / 20.0 (deep exotic)
                baseFreq = Float(self.renderedRPM / 20.0)
            }
            
            for frame in 0..<Int(frameCount) {
                var sample: Float = 0.0
                
                if (self.isCranking || self.overrunEnvelope > 0.0) {
                    let baseWhineFreq: Float
                    let cylinders: Float
                    switch self.activeProfile {
                    case .v8:
                        baseWhineFreq = 340.0
                        cylinders = 8.0
                    case .v10:
                        baseWhineFreq = 460.0
                        cylinders = 10.0
                    case .v12:
                        baseWhineFreq = 560.0
                        cylinders = 12.0
                    }
                    
                    if self.isCranking {
                        // Cylinder compression modulator (strokes per revolution = cylinders / 2)
                        let compPhase = self.phase * (cylinders / 2.0)
                        let compMod = 0.5 + 0.5 * cos(compPhase * 2.0 * Float.pi)
                        
                        // Use exponential power to sharpen the compression peak (creates punchy impulse harmonics)
                        let sharpComp = pow(compMod, 6.0)
                        
                        // Starter motor whine frequency and volume bog down heavily (85% volume drop) during compression stroke
                        let modulatedWhineFreq = baseWhineFreq * (1.0 - 0.32 * sharpComp)
                        let modulatedWhineVol = Float(0.14 * (1.0 - 0.85 * sharpComp))
                        
                        // Generate gritty triangle + sine + noise blend (to sound like metallic engaged starter gears)
                        let tri = 2.0 * abs(2.0 * (self.starterPhase - floor(self.starterPhase + 0.5))) - 1.0
                        let sine = sin(self.starterPhase * 2.0 * Float.pi)
                        let gearGrit = Float.random(in: -1.0...1.0) * 0.08
                        let starterSignal = (tri * 0.45) + (sine * 0.45) + (gearGrit * 0.1)
                        
                        self.starterPhase += modulatedWhineFreq / Float(self.sampleRate)
                        if self.starterPhase >= 1.0 { self.starterPhase -= 1.0 }
                        
                        // Compression chugs (sharp mechanical puffs & metal knocks that are audible on small speakers)
                        let chugFreq = Float(self.rpm / 60.0)
                        let chugPuff = Float.random(in: -1.0...1.0) * 0.26 * pow(compMod, 12.0)
                        let chugKnock = sin(compPhase * 2.0 * Float.pi) * 0.32 * pow(compMod, 8.0)
                        let chugSignal = chugKnock + chugPuff
                        
                        self.phase += chugFreq / Float(self.sampleRate)
                        if self.phase >= 1.0 { self.phase -= 1.0 }
                        
                        sample += (starterSignal * modulatedWhineVol) + chugSignal
                    }
                    
                    if self.overrunEnvelope > 0.0 {
                        // Starter overrunning clutch whine (rapid pitch sweep upwards as flywheel overruns starter)
                        let pitchSweep = baseWhineFreq * (2.8 - 1.8 * self.overrunEnvelope)
                        
                        // Rough mechanical sawtooth wave + grit noise (eliminates bell-like "ting" chime tones)
                        let saw = 2.0 * (self.starterPhase - floor(self.starterPhase + 0.5))
                        let grit = Float.random(in: -1.0...1.0) * 0.05
                        let overrunSignal = (saw * 0.65 + grit * 0.35) * self.overrunEnvelope * 0.06
                        sample += overrunSignal
                        
                        self.starterPhase += pitchSweep / Float(self.sampleRate)
                        if self.starterPhase >= 1.0 { self.starterPhase -= 1.0 }
                        
                        // Decay overrun over 0.25 seconds
                        self.overrunEnvelope -= 1.0 / (Float(self.sampleRate) * 0.25)
                    }
                    
                    if self.solenoidEnvelope > 0.0 {
                        // Initial starter solenoid click ("CLACK!")
                        let clackNoise = Float.random(in: -1.0...1.0) * self.solenoidEnvelope * 0.35
                        sample += clackNoise
                        
                        // Decay click over 40ms
                        self.solenoidEnvelope -= 1.0 / (Float(self.sampleRate) * 0.04)
                    }
                } else if self.isEngineRunning {
                    // Inject minor random combustion ignition jitter (±1.8%) for realistic rough texture
                    let jitterPercent = Float.random(in: -0.018...0.018)
                    let frameBaseFreq = baseFreq * (1.0 + jitterPercent)
                    
                    switch self.activeProfile {
                    case .v8:
                        // --- V8 Muscle Burble Synthesis ---
                        let saw1 = 2.0 * (self.phase - floor(self.phase + 0.5))
                        
                        let phase3 = (self.phase * 3.0).truncatingRemainder(dividingBy: 1.0)
                        let saw3 = 2.0 * (phase3 - floor(phase3 + 0.5))
                        
                        let phase5 = (self.phase * 5.0).truncatingRemainder(dividingBy: 1.0)
                        let saw5 = 2.0 * (phase5 - floor(phase5 + 0.5))
                        
                        // Sub-harmonic for crossplane throaty burble (half frequency)
                        let subPhase = self.phase * 0.5
                        let subSaw = 2.0 * (subPhase - floor(subPhase + 0.5))
                        
                        // Pulse beat modulation (7Hz offset)
                        let v8Beat = 0.65 + 0.35 * sin(self.phase * 0.5 * 2.0 * Float.pi)
                        
                        sample = (saw1 * 0.45) + (saw3 * 0.15) + (saw5 * 0.08) + (subSaw * 0.35 * v8Beat)
                        
                    case .v10:
                        // --- V10 F1 Screamer Howl Synthesis ---
                        let saw1 = 2.0 * (self.phase - floor(self.phase + 0.5))
                        
                        let phase2 = (self.phase * 2.0).truncatingRemainder(dividingBy: 1.0)
                        let saw2 = 2.0 * (phase2 - floor(phase2 + 0.5))
                        
                        // 5th Harmonic (screamer tone)
                        let phase5 = (self.phase * 5.0).truncatingRemainder(dividingBy: 1.0)
                        let saw5 = 2.0 * (phase5 - floor(phase5 + 0.5))
                        
                        // 10th Harmonic (metallic ring)
                        let phase10 = (self.phase * 10.0).truncatingRemainder(dividingBy: 1.0)
                        let saw10 = 2.0 * (phase10 - floor(phase10 + 0.5))
                        
                        // Aggressive square wave element
                        let squareVal = saw1 > 0 ? Float(0.18) : Float(-0.18)
                        
                        sample = (saw1 * 0.28) + (saw2 * 0.12) + (saw5 * 0.38) + (saw10 * 0.14) + (squareVal * 0.08)
                        
                    case .v12:
                        // --- V12 Exotic Ferrari Synthesis ---
                        let saw1 = 2.0 * (self.phase - floor(self.phase + 0.5))
                        
                        let phase2 = (self.phase * 2.0).truncatingRemainder(dividingBy: 1.0)
                        let saw2 = 2.0 * (phase2 - floor(phase2 + 0.5))
                        
                        let phase3 = (self.phase * 3.0).truncatingRemainder(dividingBy: 1.0)
                        let saw3 = 2.0 * (phase3 - floor(phase3 + 0.5))
                        
                        let phase4 = (self.phase * 4.0).truncatingRemainder(dividingBy: 1.0)
                        let saw4 = 2.0 * (phase4 - floor(phase4 + 0.5))
                        
                        let phase6 = (self.phase * 6.0).truncatingRemainder(dividingBy: 1.0)
                        let saw6 = 2.0 * (phase6 - floor(phase6 + 0.5))
                        
                        let phase12 = (self.phase * 12.0).truncatingRemainder(dividingBy: 1.0)
                        let saw12 = 2.0 * (phase12 - floor(phase12 + 0.5))
                        
                        // Valvetrain mechanical chatter noise
                        let valvetrainNoise = Float.random(in: -1.0...1.0) * 0.012
                        
                        sample = (saw1 * 0.32) + (saw2 * 0.22) + (saw3 * 0.15) + (saw4 * 0.08) + (saw6 * 0.15) + (saw12 * 0.08) + valvetrainNoise
                    }
                    
                    // Engine Shake (12Hz Tremolo Modulation) during Lugging
                    if self.isLugging {
                        let tremolo = 0.55 + 0.45 * sin(self.luggingPhase * 2.0 * Float.pi)
                        sample *= tremolo
                        
                        self.luggingPhase += 12.0 / Float(self.sampleRate)
                        if self.luggingPhase >= 1.0 { self.luggingPhase -= 1.0 }
                        
                        sample *= 1.3 // Bass load shake boost
                    }
                    
                    // Throttle volume modulation
                    let volumeMultiplier: Float = self.isGasPressed ? 0.35 : 0.18
                    sample *= volumeMultiplier
                    
                    // Phase increment (using jittered frequency)
                    self.phase += frameBaseFreq / Float(self.sampleRate)
                    if self.phase >= 1.0 { self.phase -= 1.0 }
                    
                    // 2. Synthesize High-Pitch Turbo Whine (frequency ranges 1200Hz-2200Hz)
                    if self.boostLevel > 0.05 {
                        let turboFreq = Float(1200.0 + self.boostLevel * 1000.0)
                        let turboSample = sin(self.turboPhase * 2.0 * Float.pi)
                        let turboVolume = Float(self.boostLevel * 0.06) // subtle high whine
                        sample += turboSample * turboVolume
                        
                        self.turboPhase += turboFreq / Float(self.sampleRate)
                        if self.turboPhase >= 1.0 { self.turboPhase -= 1.0 }
                    }
                }
                
                // Add Turbo Flutter ("sututututu" compressor surge) on lift-off
                if self.bovEnvelope > 0.0 {
                    let whiteNoise = Float.random(in: -1.0...1.0)
                    
                    // Decaying LFO rate: slows from 14Hz down to 8Hz as boost pressure bleeds off
                    let flutterFreq = Float(14.0 - (1.0 - self.bovEnvelope) * 6.0)
                    let modulator = 0.5 + 0.5 * sin(self.flutterPhase * 2.0 * Float.pi)
                    
                    // 1. Air hiss component
                    let airSample = whiteNoise * self.bovEnvelope * modulator * 0.22
                    
                    // 2. High-pitched JDM compressor blade whistle chirp (2600Hz down to 1800Hz)
                    let whistleFreq = Float(1800.0 + self.bovEnvelope * 800.0)
                    let whistleSample = sin(self.turboPhase * 2.0 * Float.pi)
                    let whistleSampleMod = whistleSample * self.bovEnvelope * modulator * 0.14
                    
                    sample += airSample + whistleSampleMod
                    
                    self.flutterPhase += flutterFreq / Float(self.sampleRate)
                    if self.flutterPhase >= 1.0 { self.flutterPhase -= 1.0 }
                    
                    self.turboPhase += whistleFreq / Float(self.sampleRate)
                    if self.turboPhase >= 1.0 { self.turboPhase -= 1.0 }
                    
                    // Decay flutter envelope over ~0.6 seconds
                    self.bovEnvelope -= 1.0 / (Float(self.sampleRate) * 0.6)
                }
                
                // Add exhaust pops & crackles ("pop-pop-crackle") on downshift/lift-off
                if self.popEnvelope > 0.0 {
                    let whiteNoise = Float.random(in: -1.0...1.0)
                    
                    // Low-frequency thump (sub-bass boom of exhaust burst)
                    let thumpFreq = Float(65.0)
                    let thumpSample = sin(self.popPhase * 2.0 * Float.pi) * 0.38
                    self.popPhase += thumpFreq / Float(self.sampleRate)
                    if self.popPhase >= 1.0 { self.popPhase -= 1.0 }
                    
                    // Sharp firecracker crackles (sporadic bursts)
                    var crackle: Float = 0.0
                    if Float.random(in: 0.0...1.0) < (Float(0.015) + self.popEnvelope * Float(0.04)) {
                        let crackleEnv = self.popEnvelope * Float.random(in: 0.15...0.7)
                        crackle = whiteNoise * crackleEnv * 0.95
                    }
                    
                    let popSample = (thumpSample * self.popEnvelope) + crackle
                    sample += popSample * 0.72
                    
                    // Decay pop envelope over ~0.55 seconds
                    self.popEnvelope -= 1.0 / (Float(self.sampleRate) * 0.55)
                }
                
                // Add grind crunch if grinding is active
                if self.isGrinding {
                    let noise = Float.random(in: -1.0...1.0)
                    let modFreq: Float = 18.0 // Hz modulation
                    let modPhase = self.grindPhase * 2.0 * Float.pi
                    let mod = sin(modPhase) > 0 ? Float(1.0) : Float(0.2)
                    
                    sample += noise * 0.35 * mod
                    
                    self.grindPhase += modFreq / Float(self.sampleRate)
                    if self.grindPhase >= 1.0 { self.grindPhase -= 1.0 }
                }
                
                // Update mute volume envelope (30ms smoothing ramp to prevent pops)
                if self.isMuted {
                    self.muteVolume = max(0.0, self.muteVolume - Float(1.0 / (self.sampleRate * 0.030)))
                } else {
                    self.muteVolume = min(1.0, self.muteVolume + Float(1.0 / (self.sampleRate * 0.030)))
                }
                
                // Apply mute envelope to final sample
                sample *= self.muteVolume
                
                // Copy buffer to all output channels
                for channel in 0..<abl.count {
                    let channelBuffer = abl[channel].mData?.assumingMemoryBound(to: Float.self)
                    channelBuffer?[frame] = sample
                }
            }
            
            return noErr
        }
        
        self.sourceNode = sourceNode
        engine.attach(sourceNode)
        engine.attach(eqNode)
        
        // Connect oscillator into Equalizer, and then Equalizer to Mixer
        engine.connect(sourceNode, to: eqNode, format: format)
        engine.connect(eqNode, to: mainMixer, format: format)
        
        do {
            try engine.start()
        } catch {
            print("Failed to start AVAudioEngine: \(error)")
        }
    }
    
    func setCranking(_ cranking: Bool) {
        self.isCranking = cranking
        if cranking {
            self.solenoidEnvelope = 1.0
            self.overrunEnvelope = 0.0
        } else {
            self.overrunEnvelope = 1.0
        }
    }
    
    func startEngineSound() {
        isEngineRunning = true
    }
    
    func stopEngineSound() {
        isEngineRunning = false
    }
    
    func setRPM(_ newRPM: Double, isGasPressed: Bool) {
        self.rpm = newRPM
        self.isGasPressed = isGasPressed
    }
    
    func startGrinding() {
        isGrinding = true
    }
    
    func stopGrinding() {
        isGrinding = false
    }
    
    func playClick() {
        if isMuted { return }
        // System click (tink sound)
        AudioServicesPlaySystemSound(1104)
    }
    
    func playStall() {
        if isMuted { return }
        // System warning alert sound
        AudioServicesPlaySystemSound(1005)
    }
    
    func setTurboBoost(_ boost: Double) {
        self.boostLevel = boost
    }
    
    func setLugging(_ lugging: Bool) {
        self.isLugging = lugging
        if !lugging {
            self.luggingPhase = 0.0
        }
    }
    
    func playBlowOff() {
        if isMuted { return }
        self.bovEnvelope = 1.0
    }
    
    func setEngineType(_ type: EngineType) {
        switch type {
        case .v8:
            activeProfile = .v8
            if let eq = eqNode {
                eq.bands[0].frequency = 650.0 // Heavy low-pass to focus exhaust rumble
            }
        case .v10:
            activeProfile = .v10
            if let eq = eqNode {
                eq.bands[0].frequency = 1100.0 // Higher low-pass to allow F1 screaming mid-harmonics
            }
        case .v12:
            activeProfile = .v12
            if let eq = eqNode {
                eq.bands[0].frequency = 850.0 // Balanced, warm exotic V12 tone
            }
        }
    }
    
    func triggerExhaustPops() {
        if isMuted { return }
        popPhase = 0.0 // Reset phase so the sine wave starts smoothly at 0!
        popEnvelope = 0.50
    }
}
