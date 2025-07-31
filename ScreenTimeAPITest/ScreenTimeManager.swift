//
//  ScreenTimeManager.swift
//  ScreenTimeAPITest
//
//  Created by 박준우 on 7/27/25.
//

import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

extension ManagedSettingsStore.Name {
    static let myStore: Self = .init("MyStore")
}

extension DeviceActivityName {
    static let myActivity: Self = .init("MyActivity")
    static let myActivity2: Self = .init("MyActivity2")
}

extension DeviceActivityEvent.Name {
    static let myEvent: Self = .init("MyEvent")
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
    @Published var startDate: Date = Date()
    @Published var endDate: Date = Date()
    
    var mustCheckStatus: Bool = false
    
    private let center: AuthorizationCenter = .shared
    
    private let monitor: DeviceActivityCenter = .init()
    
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
     
     스크린 타임 권한이 있는 앱은 차단되지 않는다.
     단, 차단한 후 차단한 앱의 스크린 타임 앱 권한을 설정에서 제거하면 차단된다.
     (스크린 타임 앱 권한을 다시 설정하면 차단이 풀린다.)
     
     차단된 앱을 삭제 후, 재설치 해도 차단되어 있다.
     
     같은 앱을 여러 스크린 타임 앱에서 차단한 경우,
     커스텀 쉴드를 적용한 앱들 간의 우선 순위 로직은 알 수 없지만
     쉴드를 커스텀 하지 않은 경우 커스텀 쉴드를 적용한 앱들보다 우선되는 것으로 파악
     */
    func blockImmediately() {
        self.store.shield.applications = self.selection.applicationTokens
        self.store.shield.applicationCategories = .specific(self.selection.categoryTokens, except: .init())
//        self.store.application.blockedApplications = self.selection.applications
    }
    
    func unblock() {
        self.store.shield.applications = nil
        self.store.shield.applicationCategories = nil
//        self.store.application.blockedApplications = nil
    }
    
    private func getDateComponents(date: Date) -> DateComponents {
        return Calendar.current.dateComponents([.hour, .minute], from: date)
    }
    
    func setMonitoring(_ isActivity2: Bool = false) {
        let start = self.getDateComponents(date: self.startDate)
        let end = self.getDateComponents(date: self.endDate)
        /*
         스케쥴의 간격은 최소 15분 ~ 일주일이어야 한다.
         
         warningTime은 스케쥴 시작/끝 전, 사용 한계에 도달하기 전에 warning콜백 메서드를 실행시킨다.
         (ex. warningTime 1분이면 스케쥴 시작과 끝 1분전과 사용 한계 도달하기 1분전에 콜백 메서드가 실행된다.)
         만약 스케쥴의 시작과 끝의 시간 간격보다 warningTime이 더 크다면, 스케쥴은 시작 전 콜백 메서드만 호출되는 것으로 제한된다.
         warningTime은 초 단위 설정 가능하다
         */
        let schedule = DeviceActivitySchedule(intervalStart: start, intervalEnd: end, repeats: true, warningTime: .init(minute: 1))
        /*
         threshold는 스케쥴 이내에 포함되는 앱/카테고리/웹도메인 조합에 대해 한 번 콜백을 발생시킨다.
         threshold는 초 단위 설정 가능하다
         */
        let event = DeviceActivityEvent(applications: self.selection.applicationTokens, threshold: .init(minute: 1))
        
        /*
         한 번에 모니터링할 수 있는 최대 activity는 앱과 익스텐션을 합쳐서 동시에 20개
         DeviceActivityMonitor Extension의 메모리 제한 6MB
         현재 시간이 schedule의 시간 간격 중간이더라도 시작 콜백이 호출된다.
         
         해당 DeviceActivityName을 이미 모니터링 중이라면, 덮어쓰기 된다.
         
         events의 키값인 DeviceActivityEvent.Name는 DeviceActivityName 간에 겹쳐도 덮어쓰기 되지 않는다.
         (즉, DeviceActivityEvent.Name이 같더라도, DeviceActivityName별로 따로 이벤트가 발생한다.)
         */
        do {
            try self.monitor.startMonitoring(isActivity2 ? .myActivity2 : .myActivity, during: schedule, events: [.myEvent: event])
        } catch {
            print(error)
        }
    }
    
    func removeMonitoring() {
        /*
         중단할 activity를 지정하지 않을 경우, 모든 activity를 중단된다.
         중단하는 경우에도 종료 콜백이 호출된다.
         */
        self.monitor.stopMonitoring()
    }
}
