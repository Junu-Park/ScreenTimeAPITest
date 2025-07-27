//
//  MainView.swift
//  ScreenTimeAPITest
//
//  Created by 박준우 on 7/27/25.
//

import FamilyControls
import SwiftUI

struct MainView: View {
    private let center: AuthorizationCenter = .shared
    
    var body: some View {
        VStack {
            Button("권한 요청") {
                Task {
                    do {
                        try await self.center.requestAuthorization(for: .individual)
                    } catch {
                        print(error)
                    }
                }
            }
        }
        .padding()
    }
}

#Preview {
    MainView()
}
