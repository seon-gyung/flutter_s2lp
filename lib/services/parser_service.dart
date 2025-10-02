import '../models/spi_packet.dart';
import 'package:csv/csv.dart';

class ParserService {
  List<SpiPacket> parseFile(String content, {bool isCsv = false}) {
    if (isCsv) {
      return _parseCsvFile(content);
    } else {
      return _parseTxtFile(content);
    }
  }

  List<SpiPacket> _parseTxtFile(String content) {
    final lines = content.split('\n');
    final packets = <SpiPacket>[];

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      final packet = _parseLine(line);
      if (packet != null) {
        packets.add(packet);
      }
    }

    return packets;
  }

  List<SpiPacket> _parseCsvFile(String content) {
    final packets = <SpiPacket>[];
    
    try {
      final rows = const CsvToListConverter().convert(content);
      
      if (rows.isEmpty) return packets;
      
      // 헤더 행 찾기
      final headers = rows[0].map((e) => e.toString().trim().toLowerCase()).toList();
      
      print('CSV 헤더: $headers');
      
      // 'data' 열 찾기
      int dataColumnIndex = -1;
      for (int i = 0; i < headers.length; i++) {
        if (headers[i] == 'data') {
          dataColumnIndex = i;
          break;
        }
      }
      
      print('Data 열 인덱스: $dataColumnIndex');
      
      if (dataColumnIndex == -1) {
        print('Data 열을 찾을 수 없습니다');
        return packets;
      }
      
      // 데이터 행 파싱
      int sequenceNumber = 0;
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.length <= dataColumnIndex) continue;
        
        final dataValue = row[dataColumnIndex].toString().trim();
        if (dataValue.isEmpty || dataValue == 'null') continue;
        
        print('행 $i Data 값: $dataValue');
        
        final parsedPackets = _parseDataColumnValue(dataValue, sequenceNumber);
        if (parsedPackets.isNotEmpty) {
          print('  -> ${parsedPackets.length}개 패킷 파싱됨');
        }
        packets.addAll(parsedPackets);
        sequenceNumber += parsedPackets.length;
      }
      
      print('총 파싱된 패킷: ${packets.length}');
      
    } catch (e) {
      print('CSV 파싱 오류: $e');
    }
    
    return packets;
  }

  List<SpiPacket> _parseDataColumnValue(String dataValue, int startSeq) {
    final packets = <SpiPacket>[];
    
    // 먼저 S2LP 형식 파싱 시도
    final packet = _parseLine(dataValue);
    if (packet != null) {
      packets.add(packet);
      return packets;
    }
    
    // 여러 줄로 나뉘어진 경우 처리
    final lines = dataValue.split(RegExp(r'[\n\r]+'));
    
    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;
      
      final parsedPacket = _parseLine(line);
      if (parsedPacket != null) {
        packets.add(parsedPacket);
      }
    }
    
    // S2LP 형식이 아닌 경우, 순수 헥스 데이터 처리
    if (packets.isEmpty && dataValue.isNotEmpty) {
      // "0x01 f1 00" 또는 "01f100" 형식의 헥스 데이터
      final cleanData = dataValue
          .replaceAll('0x', '')
          .replaceAll(RegExp(r'\s+'), '')
          .toUpperCase();
      
      if (RegExp(r'^[0-9A-F]+$').hasMatch(cleanData) && cleanData.length >= 2) {
        // 첫 번째 바이트로 TX/RX 판단
        final headerByte = int.parse(cleanData.substring(0, 2), radix: 16);
        final isRead = (headerByte & 0x01) != 0;
        final direction = isRead ? 'RX' : 'TX';
        
        packets.add(SpiPacket(
          direction: direction,
          sequenceNumber: startSeq,
          rawData: cleanData,
          info: _parsePacketData(cleanData, direction),
        ));
      }
    }
    
    return packets;
  }

  SpiPacket? _parseLine(String line) {
    // 패턴: S2LP SPI TX[000] : 01F100
    final regex = RegExp(r'S2LP\s+SPI\s+(TX|RX)\[(\d+)\]\s*:\s*(.*)');
    final match = regex.firstMatch(line);

    if (match == null) return null;

    final direction = match.group(1)!;
    final seqNum = int.parse(match.group(2)!);
    final data = match.group(3)!.trim();

    PacketInfo? info;
    if (data.isNotEmpty) {
      info = _parsePacketData(data, direction);
    }

    return SpiPacket(
      direction: direction,
      sequenceNumber: seqNum,
      rawData: data,
      info: info,
    );
  }

  PacketInfo? _parsePacketData(String data, String direction) {
    if (data.isEmpty) return null;

    try {
      // 헤더 바이트 추출 (첫 2자리)
      final headerByte = int.parse(data.substring(0, 2), radix: 16);
      
      // A/C 비트 (MSB): 0=주소, 1=명령
      final isCommand = (headerByte & 0x80) != 0;
      
      // W/R 비트 (LSB): 0=쓰기, 1=읽기
      final isRead = (headerByte & 0x01) != 0;

      String address = '';
      List<int> dataBytes = [];
      String description = '';

      if (data.length >= 4) {
        // 주소 추출 (2-3번째 문자)
        address = data.substring(2, 4);
        
        // 데이터 바이트 추출
        for (int i = 4; i < data.length; i += 2) {
          if (i + 2 <= data.length) {
            dataBytes.add(int.parse(data.substring(i, i + 2), radix: 16));
          }
        }
      }

      // 설명 생성
      if (isCommand) {
        description = '명령 코드: 0x$address';
      } else {
        final regName = _getRegisterName(address);
        if (isRead) {
          description = '$regName 레지스터 읽기';
          if (direction == 'RX' && dataBytes.isNotEmpty) {
            description += ' (값: ${dataBytes.map((b) => b.toRadixString(16).toUpperCase().padLeft(2, '0')).join(' ')})';
          }
        } else {
          description = '$regName 레지스터 쓰기';
          if (dataBytes.isNotEmpty) {
            description += ' (값: ${dataBytes.map((b) => b.toRadixString(16).toUpperCase().padLeft(2, '0')).join(' ')})';
          }
        }
      }

      return PacketInfo(
        headerByte: headerByte,
        isRead: isRead,
        isCommand: isCommand,
        address: address,
        dataBytes: dataBytes,
        description: description,
      );
    } catch (e) {
      return null;
    }
  }

  String _getRegisterName(String address) {
    final addr = int.tryParse(address, radix: 16);
    if (addr == null) return 'Unknown';
    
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
    
    return registerMap[addr] ?? '0x${address.toUpperCase()}';
  }

  String generateTextReport(List<SpiPacket> packets) {
    final buffer = StringBuffer();
    buffer.writeln('S2-LP SPI Packet Analysis Report');
    buffer.writeln('=' * 80);
    buffer.writeln('Total Packets: ${packets.length}');
    buffer.writeln('TX Packets: ${packets.where((p) => p.direction == 'TX').length}');
    buffer.writeln('RX Packets: ${packets.where((p) => p.direction == 'RX').length}');
    buffer.writeln('=' * 80);
    buffer.writeln();

    for (var i = 0; i < packets.length; i++) {
      final packet = packets[i];
      buffer.writeln('Packet #${i + 1}');
      buffer.writeln('  Direction: ${packet.direction}');
      buffer.writeln('  Sequence: ${packet.sequenceNumber}');
      buffer.writeln('  Raw Data: ${packet.rawData}');
      
      if (packet.info != null) {
        final info = packet.info!;
        buffer.writeln('  Header: 0x${info.headerByte.toRadixString(16).toUpperCase()}');
        buffer.writeln('  Operation: ${info.operation}');
        buffer.writeln('  Type: ${info.type}');
        buffer.writeln('  Address: 0x${info.address.toUpperCase()}');
        buffer.writeln('  Register: ${info.getRegisterName()}');
        if (info.dataBytes.isNotEmpty) {
          buffer.writeln('  Data: ${info.dataBytes.map((b) => '0x${b.toRadixString(16).toUpperCase().padLeft(2, '0')}').join(', ')}');
        }
        buffer.writeln('  Description: ${info.description}');
      }
      
      buffer.writeln('-' * 80);
    }

    return buffer.toString();
  }

  List<List<String>> generateCsvData(List<SpiPacket> packets) {
    final rows = <List<String>>[];
    
    // Header
    rows.add([
      'No',
      'Direction',
      'Sequence',
      'Raw Data',
      'Header(Hex)',
      'Operation',
      'Type',
      'Address',
      'Register Name',
      'Data Bytes',
      'Description'
    ]);

    // Data rows
    for (var i = 0; i < packets.length; i++) {
      final packet = packets[i];
      final info = packet.info;
      
      rows.add([
        (i + 1).toString(),
        packet.direction,
        packet.sequenceNumber.toString(),
        packet.rawData,
        info != null ? '0x${info.headerByte.toRadixString(16).toUpperCase()}' : '',
        info?.operation ?? '',
        info?.type ?? '',
        info != null ? '0x${info.address.toUpperCase()}' : '',
        info?.getRegisterName() ?? '',
        info?.dataBytes.map((b) => '0x${b.toRadixString(16).toUpperCase().padLeft(2, '0')}').join(' ') ?? '',
        info?.description ?? '',
      ]);
    }

    return rows;
  }
}