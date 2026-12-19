import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  Directory('assets/sounds').createSync(recursive: true);

  generateTone('assets/sounds/sharp_ping.wav', 2000, 0.5, 'sine', 10.0);
  generateTone('assets/sounds/crystal_alert.wav', 1500, 1.0, 'sine', 5.0);
  generateTone('assets/sounds/bright_chime.wav', 2500, 1.5, 'sine', 3.0);
  generateTone('assets/sounds/electric_pulse.wav', 1000, 0.2, 'square', 15.0);
  generateTone('assets/sounds/zen_bell.wav', 800, 3.0, 'sine', 1.5);
  generateTone('assets/sounds/focus_tone.wav', 1200, 2.0, 'triangle', 2.0);
  
  print('WAV files generated!');
}

void generateTone(String filename, double freq, double duration, String type, double decay) {
  int sampleRate = 44100;
  int numSamples = (sampleRate * duration).toInt();
  
  int dataSize = numSamples * 2;
  int fileSize = 36 + dataSize;
  
  var bytes = BytesBuilder();
  
  bytes.add('RIFF'.codeUnits);
  bytes.add(_int32ToBytes(fileSize));
  bytes.add('WAVE'.codeUnits);
  bytes.add('fmt '.codeUnits);
  bytes.add(_int32ToBytes(16));
  bytes.add(_int16ToBytes(1));
  bytes.add(_int16ToBytes(1));
  bytes.add(_int32ToBytes(sampleRate));
  bytes.add(_int32ToBytes(sampleRate * 2));
  bytes.add(_int16ToBytes(2));
  bytes.add(_int16ToBytes(16));
  bytes.add('data'.codeUnits);
  bytes.add(_int32ToBytes(dataSize));
  
  for (int i = 0; i < numSamples; i++) {
    double t = i / sampleRate;
    double val = 0.0;
    
    if (type == 'sine') {
      val = sin(2.0 * pi * freq * t);
    } else if (type == 'square') {
      val = sin(2.0 * pi * freq * t) > 0 ? 1.0 : -1.0;
    } else if (type == 'triangle') {
      val = 2.0 * (2.0 * (t * freq - (t * freq + 0.5).floor()).abs()) - 1.0;
    }
    
    double env = exp(-decay * t);
    val = val * env;
    
    int sample = (val * 32767).toInt();
    if (sample > 32767) sample = 32767;
    if (sample < -32768) sample = -32768;
    
    bytes.add(_int16ToBytes(sample));
  }
  
  File(filename).writeAsBytesSync(bytes.toBytes());
}

List<int> _int32ToBytes(int value) {
  var bdata = ByteData(4);
  bdata.setInt32(0, value, Endian.little);
  return bdata.buffer.asUint8List();
}

List<int> _int16ToBytes(int value) {
  var bdata = ByteData(2);
  bdata.setInt16(0, value, Endian.little);
  return bdata.buffer.asUint8List();
}
