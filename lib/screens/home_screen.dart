import 'package:flutter/material.dart';
import '../models/spi_packet.dart';
import '../services/file_service.dart';
import '../services/parser_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _fileService = FileService();
  final _parserService = ParserService();
  
  List<SpiPacket> _packets = [];
  bool _isLoading = false;
  String? _currentFileName;
  int _verboseLevel = 1; // 0: 최소, 1: 간단, 2: 상세

  Future<void> _loadFile() async {
    setState(() => _isLoading = true);

    try {
      final fileResult = await _fileService.pickFile();
      if (fileResult == null) {
        setState(() => _isLoading = false);
        return;
      }

      final isCsv = fileResult.fileType == FileResultType.csv;
      final packets = _parserService.parseFile(
        fileResult.content,
        isCsv: isCsv,
      );
      
      setState(() {
        _packets = packets;
        _isLoading = false;
        _currentFileName = 's2lp_parsed';
      });

      if (mounted) {
        final message = packets.isEmpty 
            ? 'CSV 파일에서 유효한 패킷을 찾지 못했습니다. Data 열을 확인해주세요.'
            : '${packets.length}개의 패킷을 성공적으로 파싱했습니다 (${isCsv ? 'CSV' : 'TXT'})';
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: packets.isEmpty ? Colors.orange[700] : Colors.grey[700],
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('파일 로드 중 오류 발생: $e'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }

  Future<void> _saveTxtFile() async {
    if (_packets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 파일을 로드해주세요')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final content = _parserService.generateTextReport(_packets);
      final path = await _fileService.saveTextFile(
        content,
        '${_currentFileName}_report.txt',
      );

      setState(() => _isLoading = false);

      if (mounted && path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('TXT 파일 저장 완료: $path')),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('TXT 파일 저장 중 오류 발생: $e')),
        );
      }
    }
  }

  Future<void> _saveCsvFile() async {
    if (_packets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 파일을 로드해주세요')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final rows = _parserService.generateCsvData(_packets);
      final path = await _fileService.saveCsvFile(
        rows,
        '${_currentFileName}_data.csv',
      );

      setState(() => _isLoading = false);

      if (mounted && path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV 파일 저장 완료: $path')),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV 파일 저장 중 오류 발생: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('S2-LP SPI 패킷 파서'),
        backgroundColor: Colors.grey[800],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.grey))
          : Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _loadFile,
                            icon: const Icon(Icons.folder_open),
                            label: const Text('TXT/CSV 파일 열기'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[800],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              elevation: 0,
                            ),
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton.icon(
                            onPressed: _packets.isEmpty ? null : _saveTxtFile,
                            icon: const Icon(Icons.text_snippet),
                            label: const Text('TXT 보고서 저장'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[700],
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey[300],
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              elevation: 0,
                            ),
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton.icon(
                            onPressed: _packets.isEmpty ? null : _saveCsvFile,
                            icon: const Icon(Icons.table_chart),
                            label: const Text('CSV 데이터 저장'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[700],
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey[300],
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              elevation: 0,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_packets.isNotEmpty) ...[
                        Card(
                          elevation: 0,
                          color: Colors.grey[50],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.grey[300]!),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildStatItem(
                                  '총 패킷',
                                  _packets.length.toString(),
                                  Icons.all_inbox,
                                ),
                                _buildStatItem(
                                  'TX 패킷',
                                  _packets.where((p) => p.direction == 'TX').length.toString(),
                                  Icons.upload,
                                ),
                                _buildStatItem(
                                  'RX 패킷',
                                  _packets.where((p) => p.direction == 'RX').length.toString(),
                                  Icons.download,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Verbose Level:',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(width: 16),
                            _buildVerboseButton(1, 'Level 1 (간단)'),
                            const SizedBox(width: 8),
                            _buildVerboseButton(2, 'Level 2 (상세)'),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: _packets.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.upload_file,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'TXT 파일을 업로드하여 시작하세요',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _packets.length,
                          itemBuilder: (context, index) {
                            final packet = _packets[index];
                            if (_verboseLevel == 1) {
                              return _buildPacketLevel1(packet, index);
                            } else {
                              return _buildPacketLevel2(packet, index);
                            }
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildVerboseButton(int level, String label) {
    final isSelected = _verboseLevel == level;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _verboseLevel = level;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.grey[800] : Colors.grey[300],
        foregroundColor: isSelected ? Colors.white : Colors.grey[700],
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
      child: Text(label),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Colors.grey[700]),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  // Level 1: 간단한 한 줄 표시
  Widget _buildPacketLevel1(SpiPacket packet, int index) {
    final directionColor = packet.direction == 'TX' 
        ? Colors.grey[700]
        : Colors.grey[600];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: directionColor,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              packet.direction,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              packet.info != null
                  ? '${packet.info!.getRegisterName()} - ${packet.info!.operation}'
                  : packet.rawData.isEmpty ? '(Empty)' : packet.rawData,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[800],
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Seq: ${packet.sequenceNumber}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  // Level 2: 상세 정보 표시
  Widget _buildPacketLevel2(SpiPacket packet, int index) {
    final directionColor = packet.direction == 'TX' 
        ? Colors.grey[700]
        : Colors.grey[600];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey[300]!),
      ),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: directionColor,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            packet.direction,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          '패킷 #${index + 1} - Seq: ${packet.sequenceNumber}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        subtitle: Text(
          packet.info?.description ?? packet.rawData,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.grey[600]),
        ),
        children: [
          Container(
            color: Colors.grey[50],
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('원본 데이터', packet.rawData),
                if (packet.info != null) ...[
                  Divider(height: 24, color: Colors.grey[300]),
                  _buildDetailRow(
                    '헤더',
                    '0x${packet.info!.headerByte.toRadixString(16).toUpperCase()}',
                  ),
                  _buildDetailRow('작업', packet.info!.operation),
                  _buildDetailRow('유형', packet.info!.type),
                  _buildDetailRow(
                    '주소',
                    '0x${packet.info!.address.toUpperCase()}',
                  ),
                  _buildDetailRow('레지스터', packet.info!.getRegisterName()),
                  if (packet.info!.dataBytes.isNotEmpty)
                    _buildDetailRow(
                      '데이터',
                      packet.info!.dataBytes
                          .map((b) => '0x${b.toRadixString(16).toUpperCase().padLeft(2, '0')}')
                          .join(', '),
                    ),
                  Divider(height: 24, color: Colors.grey[300]),
                  _buildDetailRow('설명', packet.info!.description),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'monospace',
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }
}