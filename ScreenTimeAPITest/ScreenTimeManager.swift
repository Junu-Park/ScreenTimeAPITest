//
//  ScreenTimeManager.swift
//  ScreenTimeAPITest
//
//  Created by 박준우 on 7/27/25.
//

import Combine
import FamilyControls
import Foundation

/*
 AuthorizationCenter가 초기화될 때, authorizationStatus 프로퍼티는 항상 .notDetermined
 
 AuthorizationCenter의 authorizationStatus 프로퍼티를 사용하지 않고 직접 관련 변수를 만들어 관리하는 이유
 => 설정 앱에서 권한을 수정한 경우, 동기화가 되지 않음
 */

final class ScreenTimeManager: ObservableObject {
    @Published var authStatus: AuthorizationStatus = .notDetermined
    
    /*
     FamilyActivitySelection 이니셜라이저의 includeEntireCategory를 true로 설정하지 않으면
     카테고리를 선택했을 때, FamilyActivitySelection 인스턴스에
     applicationTokens 프로퍼티에 해당 카테고리의 포함된 앱들의 토큰이 추가되지 않는다.
     */
    @Published var selection: FamilyActivitySelection = .init(includeEntireCategory: true)
    
    var mustCheckStatus: Bool = false
    
    private let center: AuthorizationCenter = .shared
    
    @MainActor
    func checkStatusRequestAuth() async {
        if self.mustCheckStatus { self.mustCheckStatus = false }
        
        do {
            try await self.center.requestAuthorization(for: .individual)
            
            self.authStatus = .approved
        } catch let error {
            print(error)
            self.authStatus = .notDetermined
        }
    }
    
    func revokeAuth() {
        self.center.revokeAuthorization { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                print("revokeAuthorization success")
                
                DispatchQueue.main.async {
                    self.authStatus = .notDetermined
                }
            case .failure(let error):
                print("revokeAuthorization failure: \(error)")
            }
        }
    }
}
