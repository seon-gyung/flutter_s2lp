class SpiPacket {
  final String direction; // 'TX' or 'RX'
  final int sequenceNumber;
  final String rawData;
  final PacketInfo? info;

  SpiPacket({
    required this.direction,
    required this.sequenceNumber,
    required this.rawData,
    this.info,
  });

  @override
  String toString() {
    return 'S2LP SPI $direction[$sequenceNumber] : $rawData';
  }
}

class PacketInfo {
  final int headerByte;
  final bool isRead;
  final bool isCommand;
  final String address;
  final List<int> dataBytes;
  final String description;

  PacketInfo({
    required this.headerByte,
    required this.isRead,
    required this.isCommand,
    required this.address,
    required this.dataBytes,
    required this.description,
  });

  String get operation => isRead ? 'Read' : 'Write';
  String get type => isCommand ? 'Command' : 'Register';
  
  String getRegisterName() {
    if (isCommand) return 'CMD';
    
    final addr = int.tryParse(address, radix: 16);
    if (addr == null) return 'Unknown';
    
    // S2-LP 레지스터 맵핑 (주요 레지스터만)
    final registerMap = {
      0x00: 'GPIO0_CONF',
      0x01: 'GPIO1_CONF',
      0x02: 'GPIO2_CONF',
      0x03: 'GPIO3_CONF',
      0x05: 'SYNT3',
      0x06: 'SYNT2',
      0x07: 'SYNT1',
      0x08: 'SYNT0',
      0xF0: 'DEVICE_INFO1',
      0xF1: 'DEVICE_INFO0',
      0xFA: 'IRQ_STATUS3',
      0xFB: 'IRQ_STATUS2',
      0xFC: 'IRQ_STATUS1',
      0xFD: 'IRQ_STATUS0',
    };
    
    return registerMap[addr] ?? '0x${addr.toRadixString(16).toUpperCase()}';
  }
}