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
    
    @StateObject private var manager: ScreenTimeManager = .init()
    
    @State private var showPicker: Bool = false
    
    var body: some View {
        VStack(spacing: 16) {
            Text("권한 상태: \(self.manager.authStatus)")
            
            Button("권한 요청") {
                Task {
                    await self.manager.checkStatusRequestAuth()
                }
            }
            
            Button("권한 철회") {
                self.manager.revokeAuth()
            }
            
            Button("차단 항목 선택") {
                self.showPicker.toggle()
            }
            
            HStack(spacing: 16) {
                Button("즉시 차단") {
                    self.manager.immediatelyBlock()
                }
                
                Button("즉시 차단 해제") {
                    self.manager.releaseImmediatelyBlock()
                }
            }
        }
        .task {
            await self.manager.checkStatusRequestAuth()
        }
        .onChange(of: self.phase) { value in
            if value == .background {
                self.manager.mustCheckStatus = true
                return
            }
            
            if value == .active, self.manager.mustCheckStatus {
                Task {
                    await self.manager.checkStatusRequestAuth()
                }
            }
        }
        .familyActivityPicker(headerText: "헤더 텍스트", footerText: "푸터 텍스트", isPresented: self.$showPicker, selection: self.$manager.selection)
    }
}

#Preview {
    MainView()
}
