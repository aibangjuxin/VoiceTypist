import AppKit
import Carbon

// 简单的热键测试程序

class SimpleHotkeyTest {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    
    init() {
        print("🔧 初始化热键监听...")
        setupMonitors()
    }
    
    func setupMonitors() {
        // 全局监听
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged, .keyDown, .keyUp]) { event in
            print("📥 全局事件: type=\(event.type.rawValue), keyCode=\(event.keyCode), modifiers=\(event.modifierFlags.rawValue)")
        }
        
        // 本地监听
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown, .keyUp]) { event in
            print("📥 本地事件: type=\(event.type.rawValue), keyCode=\(event.keyCode), modifiers=\(event.modifierFlags.rawValue)")
            return event
        }
        
        if globalMonitor != nil {
            print("✅ 全局监听器已设置")
        } else {
            print("❌ 全局监听器设置失败")
        }
        
        if localMonitor != nil {
            print("✅ 本地监听器已设置")
        } else {
            print("❌ 本地监听器设置失败")
        }
        
        print("🎯 请按任意键测试...")
        print("🎯 右侧Command键码: 0x36 (54)")
        print("🎯 左侧Command键码: 0x37 (55)")
    }
}

// 创建应用
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

// 创建测试对象
let test = SimpleHotkeyTest()

// 运行应用
print("🚀 应用启动，等待键盘事件...")
app.run()
