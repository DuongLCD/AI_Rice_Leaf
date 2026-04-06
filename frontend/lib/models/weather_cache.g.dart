// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weather_cache.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class WeatherCacheAdapter extends TypeAdapter<WeatherCache> {
  @override
  final int typeId = 1;

  @override
  WeatherCache read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WeatherCache(
      lat: fields[0] as double,
      lon: fields[1] as double,
      data: (fields[2] as Map).cast<String, dynamic>(),
      updatedAt: fields[3] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, WeatherCache obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.lat)
      ..writeByte(1)
      ..write(obj.lon)
      ..writeByte(2)
      ..write(obj.data)
      ..writeByte(3)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeatherCacheAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
