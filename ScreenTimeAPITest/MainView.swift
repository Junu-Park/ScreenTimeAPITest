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
    
    var body: some View {
        VStack(spacing: 8) {
            Text("권한 상태: \(self.manager.authStatus)")
            
            Button("권한 요청") {
                Task {
                    await self.manager.checkStatusRequestAuth()
                }
            }
            
            Button("권한 철회") {
                self.manager.revokeAuth()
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
    }
}

#Preview {
    MainView()
}
