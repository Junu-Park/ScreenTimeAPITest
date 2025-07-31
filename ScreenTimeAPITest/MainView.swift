//
//  MainView.swift
//  ScreenTimeAPITest
//
//  Created by 박준우 on 7/27/25.
//

import Combine
import FamilyControls
import SwiftUI

struct MainView: View {
    @Environment(\.scenePhase) var phase
    
    @StateObject private var stManager: ScreenTimeManager = .init()
    
    @State private var showPicker: Bool = false
    @State private var isActivity2: Bool = false
    
    private var notiManager: NotificationManager = .shared
    
    var body: some View {
        VStack(spacing: 16) {
            Text("권한 상태: \(self.stManager.authStatus)")
            
            Button("권한 요청") {
                Task {
                    await self.stManager.checkStatusRequestAuth()
                }
            }
            
            Button("권한 철회") {
                self.stManager.revokeAuth()
            }
            
            Button("차단 항목 선택") {
                self.showPicker.toggle()
            }
            
            HStack(spacing: 16) {
                Button("즉시 차단") {
                    self.stManager.blockImmediately()
                }
                
                Button("즉시 차단 해제") {
                    self.stManager.unblock()
                }
            }
            
            DatePicker("시작", selection: self.$stManager.startDate, displayedComponents: [.hourAndMinute])
            DatePicker("끝", selection: self.$stManager.endDate, displayedComponents: [.hourAndMinute])
            
            HStack(spacing: 16) {
                Toggle("Activity2", isOn: self.$isActivity2)
                
                Button("스케쥴 등록") {
                    self.stManager.setMonitoring(self.isActivity2)
                }
                
                Button("스케쥴 제거") {
                    self.stManager.removeMonitoring()
                }
            }
        }
        .padding(16)
        .task {
            await self.notiManager.requestAuth()
            await self.stManager.checkStatusRequestAuth()
        }
        .onChange(of: self.phase) { value in
            if value == .background {
                self.stManager.mustCheckStatus = true
                return
            }
            
            if value == .active, self.stManager.mustCheckStatus {
                Task {
                    await self.stManager.checkStatusRequestAuth()
                }
            }
        }
        .familyActivityPicker(headerText: "헤더 텍스트", footerText: "푸터 텍스트", isPresented: self.$showPicker, selection: self.$stManager.selection)
    }
}

#Preview {
    MainView()
}
