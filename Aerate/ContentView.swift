//
//  ContentView.swift
//  Aerate
//
//  Created by Daniel Watson on 8/25/25.
//

import SwiftUI

struct MeasurementView: View {
    let title: String
    let icon: String
    let value: Float
    let units: String
    let minValue: Float
    let maxValue: Float

    let gradient = Gradient(colors: [.green, .yellow, .orange, .red])

    var body: some View {
        VStack {
            Gauge(value: value, in: minValue...maxValue) {
                Label(title, systemImage: icon)
                    .font(.headline)
            } currentValueLabel: {
                Text("\(value.formatted(.number.precision(.fractionLength(1))))\(units)")
            } minimumValueLabel: {
                Text("\(minValue.formatted(.number.precision(.fractionLength(0))))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } maximumValueLabel: {
                Text("\(maxValue.formatted(.number.precision(.fractionLength(0))))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .gaugeStyle(.accessoryLinearCapacity)
            //.tint(gradient)
            .padding(.horizontal)
        }
    }
}

struct ContentView: View {
    @State private var name: String? = nil
    @State private var data: WaveData = .init()
    @State private var scanning = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if scanning {
                    ProgressView()
                        .controlSize(.small)
                }
                Text(name ?? "Searching...")
                    .font(.headline)
                Spacer()
                Button("Refresh") {
                    scanning = true
                    Aerate.shared.startScanning { name, data in
                        self.scanning = false
                        self.name = name
                        self.data = data
                    }
                }
                Button("Quit") {
                    NSApp.terminate(nil)
                }
            }
            .padding()

            Divider()

            Grid(verticalSpacing: 10) {
                GridRow {
                    MeasurementView(
                        title: "Temperature",
                        icon: "thermometer.medium",
                        value: data.temperatureInF,
                        units: "°F",
                        minValue: 32,
                        maxValue: 100
                    )
                    MeasurementView(
                        title: "Humidity",
                        icon: "humidity",
                        value: data.humidity,
                        units: "%",
                        minValue: 0,
                        maxValue: 100
                    )
                }

                GridRow {
                    MeasurementView(
                        title: "Pressure",
                        icon: "gauge.open.with.lines.needle.33percent",
                        value: data.pressureInHg,
                        units: " inHg",
                        minValue: 26,
                        maxValue: 32
                    )
                    MeasurementView(
                        title: "Radon",
                        icon: "exclamationmark.triangle",
                        value: data.radon1DayAverageInPCiL,
                        units: " pCi/L",
                        minValue: 0,
                        maxValue: 4
                    )
                }

                GridRow {
                    MeasurementView(
                        title: "CO2",
                        icon: "carbon.dioxide.cloud",
                        value: data.co2,
                        units: " ppb",
                        minValue: 0,
                        maxValue: 1500
                    )
                    MeasurementView(
                        title: "VOC",
                        icon: "atom",
                        value: data.voc,
                        units: " ppb",
                        minValue: 0,
                        maxValue: 1000
                    )
                }
            }
            .padding(.vertical)
        }
        .frame(width: 350, height: 250)
        .task {
            scanning = true
            Aerate.shared.startScanning { name, data in
                self.scanning = false
                self.name = name
                self.data = data
            }
        }
    }
}

#Preview {
    ContentView()
}
