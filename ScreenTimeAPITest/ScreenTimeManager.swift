//
//  ScreenTimeManager.swift
//  ScreenTimeAPITest
//
//  Created by 박준우 on 7/27/25.
//

import Combine
import FamilyControls
import Foundation
import ManagedSettings

extension ManagedSettingsStore.Name {
    static let myStore: Self = .init("MyStore")
}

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
    
    /*
     고유한 이름을 가진 ManagedSettingsStore를
     iOS 15에서는 프로세스 당 1개
     iOS 16에서는 프로세스 당 50개
     까지 만들 수 있다.
     */
    private let store: ManagedSettingsStore = .init(named: .myStore)
    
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
    
    /*
     한 번에 최대 50개의 앱을 막을 수 있다.(50개 넘게 선택해서 차단하면, 차단이 되지 않는다.)
     단, 카테고리를 통한 차단은 위 제약에 걸리지 않는다.(개별 50개 이상 앱과 카테고리를 선택할 경우, 카테고리만 차단된다.)
     shield 프로퍼티를 통한 차단과 application.blockedApplications 프로퍼티를 통한 차단은 다른 효과를 낸다.
     후자 같은 경우에는 아예 앱이 휴대폰에서 사라지게 된다.(삭제가 되는 것은 아니다.)
     */
    func immediatelyBlock() {
        self.store.shield.applications = self.selection.applicationTokens
        self.store.shield.applicationCategories = .specific(self.selection.categoryTokens, except: .init())
//        self.store.application.blockedApplications = self.selection.applications
    }
    
    func releaseImmediatelyBlock() {
        self.store.shield.applicationCategories = nil
//        self.store.application.blockedApplications = nil
    }
}
