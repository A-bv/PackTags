import MetricKit

final class MetricsReporter: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    func start() {
        MXMetricManager.shared.add(self)
    }

    func didReceive(_ payloads: [MXMetricPayload]) {
        for payload in payloads {
            guard let text = String(data: payload.jsonRepresentation(), encoding: .utf8) else { continue }
            AppLogger.metrics.info("MetricKit metrics: \(text, privacy: .public)")
        }
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads {
            guard let text = String(data: payload.jsonRepresentation(), encoding: .utf8) else { continue }
            AppLogger.metrics.error("MetricKit diagnostic: \(text, privacy: .public)")
        }
    }
}
