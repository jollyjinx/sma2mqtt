//
//  DeviceTests.swift
//

import BinaryCoder
import Foundation
import JLog
@testable import sma2mqttLibrary
import Testing

struct DeviceTests
{
    @Test
    func gridEnergyCounters() throws
    {
        // Import and export in watt-seconds, followed by an unrelated reactive counter.
        let data = """
        534d 4100 0030 0010 6069 0001 0000 0001 0000 0000
        0001 0800 0000 0000 0044 aa20
        0002 0800 0000 0000 0089 5440
        0003 0800 0000 0000 0000 0000
        0000 0000
        """.hexStringToData()
        let counters = try SMAPacket(data: data).obis
        #expect(counters.map(\.mqtt) == [.visible, .visible, .invisible])
        let published = counters.filter { $0.mqtt == .visible }
        #expect(published.map(\.topic) == ["counter/totalusage", "counter/totalfeedin"])

        struct Payload: Decodable
        {
            let unit: String
            let value: Decimal
        }
        let payloads = try published.map { try JSONDecoder().decode(Payload.self, from: JSONEncoder().encode($0)) }
        #expect(payloads.map(\.unit) == ["kWh", "kWh"])
        #expect(payloads.map(\.value) == [1.25, 2.5])
    }

    @Test(.enabled(if: ProcessInfo.processInfo.shouldRunIntegrationTests, "Requires --run-integration-tests or SMA_INTEGRATION_TESTS=1."))
    func sunnyManager() async throws
    {
        let smaDevice = try await SMADevice(address: "10.112.16.10")
        let isHomeManager = await smaDevice.isHomeManager

        #expect(isHomeManager)
    }

    @Test
    func sunnyDiscoveryPacketResponse() throws
    {
        let data = """
        534d 4100 0004 02a0 0000 0001 0002 0000 0001 0004 0010 0001 0003 0004 0020 0000 0001 0004 0030 0a70 100a 0004 0040 0000 0000 0002 0070 ef0c 0001 0080 0000 0000 00
        534d 4100 0004 02a0 0000 0001 0002 0000 0001 0004 0010 0001 0003 0004 0020 0000 0001 0004 0030 0a70 100d                     0002 0070 ef0c 00             0000 00
        534d 4100 0004 02a0 0000 0001 0002 0000 0001 0004 0010 0001 0003 0004 0020 0000 0001 0004 0030 0a70 100e 0004 0040 0000 0000 0002 0070 ef0c 0001 0080 0000 0000 00
        534d 4100 0004 02a0 0000 0001 0002 0000 0001 0004 0010 0001 0003 0004 0020 0000 0001 0004 0030 0a70 100f 0004 0040 0000 0000 0002 0070 ef0c 0001 0080 0000 0000 00
        """.hexStringToData()
        let binaryDecoder = BinaryDecoder(data: [UInt8](data))

        while !binaryDecoder.isAtEnd
        {
            let packet = try SMAPacket(fromBinary: binaryDecoder)
            JLog.debug("Packet:\(packet.json)")
        }

        #expect(binaryDecoder.isAtEnd)
    }
}
