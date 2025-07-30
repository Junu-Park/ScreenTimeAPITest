//
//  NotificationManager.swift
//  ScreenTimeAPITest
//
//  Created by 박준우 on 7/29/25.
//

import Foundation
import UserNotifications

final class NotificationManager: NSObject {
    static let shared: NotificationManager = .init()
    
    private let center: UNUserNotificationCenter = .current()
    
    private override init() {
        super.init()
        
        self.center.delegate = self
    }
    
    func requestAuth() async {
        do {
            try await self.center.requestAuthorization(options: [.alert, .sound])
        } catch {
            print(error)
        }
    }
    
    func setNoti(identifier: String, title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        do {
            try await self.center.add(request)
        } catch {
            print(error)
        }
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        return [.banner, .list, .sound]
    }
}
