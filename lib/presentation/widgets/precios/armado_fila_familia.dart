/// Una fila de la lista del paso de familias: la familia del catalogo y, si ya
/// esta cargada, lo que tiene en la propuesta. La comparten la lista "de a una"
/// y la carga en lote (`armado_lote_tabla.dart`).
library;

import 'package:flutter/foundation.dart';

import 'package:bosque_flutter/domain/entities/armado_propuesta_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/familia_vista.dart';

@immutable
class FilaFamilia {
  const FilaFamilia({
    required this.codigo,
    this.familia,
    this.armada,
    this.parcial,
  });

  final int codigo;

  /// Con un filtro de alcance, cuantos de sus articulos entran y cuantos tiene.
  /// Null si la familia entra entera.
  final ({int dentro, int total})? parcial;

  FilaFamilia conParcial(({int dentro, int total})? p) =>
      FilaFamilia(codigo: codigo, familia: familia, armada: armada, parcial: p);

  /// Null cuando la familia esta en la propuesta pero ya no esta activa.
  final FamiliaVista? familia;

  final FamiliaArmadaEntity? armada;

  bool get enPropuesta => armada != null;

  bool get activa => familia != null;

  String get descripcion =>
      familia?.descripcion ?? 'Ya no figura entre las familias activas';

  String get proveedor => familia?.proveedorSap ?? '';

  String get grupo => familia?.grupoFamiliaSap ?? '';

  String get textoBuscable => familia?.textoBuscable ?? '$codigo'.toLowerCase();

  /// Lo primero que se lee de la familia: el grupo y el color. Tipo y rango van
  /// aparte, en sus chips.
  String get nombre {
    final f = familia;
    if (f == null) return descripcion;
    final partes = [
      for (final p in [f.grupoFamiliaSap, f.color])
        if (p.trim().isNotEmpty) p.trim(),
    ];
    return partes.isEmpty ? 'Sin descripción' : partes.join(' · ');
  }

  /// Proveedor y presentacion, para la segunda linea.
  String get detalle {
    final f = familia;
    if (f == null) return '';
    return [
      for (final p in [f.proveedorSap, f.presentacion])
        if (p.trim().isNotEmpty) p.trim(),
    ].join(' · ');
  }

  /// LIVIANO, MEDIANO, PESADO...: vacio si la familia no tiene.
  String get tipo => familia?.tipo.trim() ?? '';

  /// "55-105 g" desde "[ 55.00 - 105.00 ]".
  String? get rangoCorto => rangoGramajeCorto(familia?.rangoGramaje ?? '');

  double? get costoActual =>
      familia == null || familia!.sinCosto ? null : familia!.costoTM;

  double? get costoPropuesto => armada?.costoSug;

  /// Cuanto se mueve un costo contra el vigente, en porcentaje. Null si falta
  /// alguno de los dos: sin base no hay variacion.
  double? variacionDe(double? costo) {
    final actual = costoActual;
    if (actual == null || costo == null || actual <= 0) return null;
    return (costo - actual) / actual * 100;
  }

  double? get variacionCosto => variacionDe(costoPropuesto);
}

/// "[ 55.00 - 105.00 ]" -> "55-105 g". Si no se reconoce el formato se muestra
/// lo que vino, sin los corchetes; vacio -> null.
String? rangoGramajeCorto(String crudo) {
  final limpio = crudo.replaceAll(RegExp(r'[\[\]]'), '').trim();
  if (limpio.isEmpty) return null;
  final m = RegExp(r'^([\d.,]+)\s*-\s*([\d.,]+)$').firstMatch(limpio);
  if (m == null) return limpio;
  String g(String s) {
    final v = double.tryParse(s.replaceAll(',', '.'));
    return v == null ? s : gramajeATexto(v);
  }

  return '${g(m[1]!)}-${g(m[2]!)} g';
}
