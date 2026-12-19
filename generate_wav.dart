import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  Directory('assets/sounds').createSync(recursive: true);
  final file = File('assets/sounds/flee_alarm.wav');
  
  final sampleRate = 44100;
  final duration = 1.0;
  final frames = (sampleRate * duration).toInt();
  final frequency = 3000.0;
  
  // WAV Header (44 bytes)
  var byteData = ByteData(44 + frames * 2);
  
  // RIFF chunk descriptor
  byteData.setUint32(0, 0x52494646, Endian.big); // 'RIFF'
  byteData.setUint32(4, 36 + frames * 2, Endian.little); // chunk size
  byteData.setUint32(8, 0x57415645, Endian.big); // 'WAVE'
  
  // fmt sub-chunk
  byteData.setUint32(12, 0x666D7420, Endian.big); // 'fmt '
  byteData.setUint32(16, 16, Endian.little); // subchunk1 size
  byteData.setUint16(20, 1, Endian.little); // audio format (PCM)
  byteData.setUint16(22, 1, Endian.little); // num channels
  byteData.setUint32(24, sampleRate, Endian.little); // sample rate
  byteData.setUint32(28, sampleRate * 2, Endian.little); // byte rate
  byteData.setUint16(32, 2, Endian.little); // block align
  byteData.setUint16(34, 16, Endian.little); // bits per sample
  
  // data sub-chunk
  byteData.setUint32(36, 0x64617461, Endian.big); // 'data'
  byteData.setUint32(40, frames * 2, Endian.little); // data size
  
  for (int i = 0; i < frames; i++) {
    double t = i / sampleRate;
    double sample = sin(2 * pi * frequency * t);
    int intSample = (sample * 32767).toInt();
    byteData.setInt16(44 + i * 2, intSample, Endian.little);
  }
  
  file.writeAsBytesSync(byteData.buffer.asUint8List());
}
