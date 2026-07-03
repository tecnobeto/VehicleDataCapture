//
//  VehicleDataCaptureApp.swift
//  VehicleDataCapture
//
//  Created by Humberto Castro on 01/07/26.
//

import SwiftUI

@main
struct VehicleDataCaptureApp: App {
    var body: some Scene {
        WindowGroup {
            // Composition root: assemble the mock data source, repository, and flow.
            VehicleCaptureFlowView(
                repository: VehicleRepositoryImpl(remote: MockRemoteVehicleDataSource())
            )
        }
    }
}
