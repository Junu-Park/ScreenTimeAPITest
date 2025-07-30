//
//  DeviceActivityMonitorExtension.swift
//  MonitorExtension
//
//  Created by 박준우 on 7/29/25.
//

import DeviceActivity

// Optionally override any of the functions below.
// Make sure that your class name matches the NSExtensionPrincipalClass in your Info.plist.
class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        Task {
            await NotificationManager.shared.setNoti(identifier: activity.rawValue + "intervalDidStart", title: activity.rawValue, body: "intervalDidStart")
        }
    }
    
    /*
     모니터링이 실행되는 도중에 앱에서 권한 취소 메서드를 호출하거나,
     설정 앱에서 권한을 제거하는 경우(앱이 suspend 상태여도)에도 해당 메서드가 호출된다.
     단, DeviceActivityCenter의 activities 프로퍼티에 해당 activity는 포함되지 않는다.
     (즉, DeviceActivityCenter의 schedule 메서드를 호출해도 nil이 return된다.)
     (정상 종료된 경우에는 무관)
     */
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        Task {
            if DeviceActivityCenter().schedule(for: activity) != nil {
                await NotificationManager.shared.setNoti(identifier: activity.rawValue + "intervalDidEnd", title: activity.rawValue, body: "intervalDidEnd 정상 종료")
            } else {
                /*
                 권한 제거, stopMonitoring 메서드 호출인 경우
                 */
                await NotificationManager.shared.setNoti(identifier: activity.rawValue + "intervalDidEnd", title: activity.rawValue, body: "intervalDidEnd 비정상 종료")
            }
        }
    }
    
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        Task {
            await NotificationManager.shared.setNoti(identifier: activity.rawValue + "eventDidReachThreshold", title: activity.rawValue, body: "eventDidReachThreshold")
        }
    }
    
    override func intervalWillStartWarning(for activity: DeviceActivityName) {
        super.intervalWillStartWarning(for: activity)
        Task {
            await NotificationManager.shared.setNoti(identifier: activity.rawValue + "intervalWillStartWarning", title: activity.rawValue, body: "intervalWillStartWarning")
        }
    }
    
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        Task {
            await NotificationManager.shared.setNoti(identifier: activity.rawValue + "intervalWillEndWarning", title: activity.rawValue, body: "intervalWillEndWarning")
        }
    }
    
    override func eventWillReachThresholdWarning(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventWillReachThresholdWarning(event, activity: activity)
        Task {
            await NotificationManager.shared.setNoti(identifier: activity.rawValue + "eventWillReachThresholdWarning", title: activity.rawValue, body: "eventWillReachThresholdWarning")
        }
    }
}
