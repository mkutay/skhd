import AppKit

// These macOS functions are private, so look them up at runtime.
func symbol<T>(_ framework: String, _ name: String) -> T? {
    let path = "/System/Library/PrivateFrameworks/\(framework).framework/\(framework)"
    guard let library = dlopen(path, RTLD_LAZY), let address = dlsym(library, name) else { return nil }
    return unsafeBitCast(address, to: T.self)
}

func isLocked() -> Bool {
    let session = CGSessionCopyCurrentDictionary() as? [String: Any]
    return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
}

func lockScreen() -> Bool {
    let lock: (@convention(c) () -> Int32)? = symbol("login", "SACLockScreenImmediate")
    guard !isLocked(), lock?() == 0 else { return false }
    for _ in 0..<50 {
        if isLocked() { return true }
        usleep(100_000)
    }
    return isLocked()
}

func builtInBrightness() -> (display: CGDirectDisplayID, level: Float)? {
    let read: (@convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32)? =
        symbol("DisplayServices", "DisplayServicesGetBrightness")
    for screen in NSScreen.screens {
        var level: Float = 0
        if let id = screen.deviceDescription[.init("NSScreenNumber")] as? CGDirectDisplayID,
           CGDisplayIsBuiltin(id) != 0, read?(id, &level) == 0 {
            return (id, level)
        }
    }
    return nil
}

let setBrightness: (@convention(c) (UInt32, Float) -> Int32)? =
    symbol("DisplayServices", "DisplayServicesSetBrightness")
let previous = builtInBrightness()

guard lockScreen() else { exit(1) }
if let previous { _ = setBrightness?(previous.display, 0) }

// Let the lock screen finish waking before switching off the displays.
sleep(1)
if isLocked() {
    let pmset = URL(fileURLWithPath: "/usr/bin/pmset")
    do { try Process.run(pmset, arguments: ["displaysleepnow"]).waitUntilExit() }
    catch { NSLog("Could not turn off displays: %@", error.localizedDescription) }
}

while isLocked() { sleep(1) } // caffeinate -i lasts until this script exits.
if let previous { _ = setBrightness?(previous.display, previous.level) }
