import 'package:bosque_flutter/core/utils/precio_tonelada.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('precioToneladaUsd', () {
    test('Bs: precio × UTM ÷ TC', () {
      expect(
        precioToneladaUsd(precio: 100, utm: 10, moneda: 'BS', tipoCambio: 5),
        200,
      );
      // Caso de la hoja de detalle: 1,085.85 Bs, UTM 68.04, TC 6.96.
      expect(
        precioToneladaUsd(
          precio: 1085.85,
          utm: 68.04,
          moneda: 'BS',
          tipoCambio: 6.96,
        ),
        closeTo(10615.12, 0.01),
      );
    });

    test('moneda nula se toma como Bs', () {
      expect(
        precioToneladaUsd(precio: 100, utm: 10, moneda: null, tipoCambio: 5),
        200,
      );
    });

    test('USD: precio × UTM, sin TC', () {
      expect(precioToneladaUsd(precio: 100, utm: 10, moneda: 'USD'), 1000);
    });

    test('sin dato suficiente no hay cifra', () {
      // Bs sin TC, o con TC inválido.
      expect(precioToneladaUsd(precio: 100, utm: 10, moneda: 'BS'), isNull);
      expect(
        precioToneladaUsd(precio: 100, utm: 10, moneda: 'BS', tipoCambio: 0),
        isNull,
      );
      // UTM o precio sin valor.
      expect(
        precioToneladaUsd(precio: 100, utm: 0, moneda: 'BS', tipoCambio: 5),
        isNull,
      );
      expect(
        precioToneladaUsd(precio: 0, utm: 10, moneda: 'BS', tipoCambio: 5),
        isNull,
      );
      // Moneda desconocida.
      expect(
        precioToneladaUsd(precio: 100, utm: 10, moneda: 'EUR', tipoCambio: 5),
        isNull,
      );
    });
  });
}
