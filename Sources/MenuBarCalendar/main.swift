import AppKit

if CommandLine.arguments.contains("--ek-write-test") {
    EKWriteTest.run()
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // живём только в меню-баре, без иконки в Dock
app.run()
