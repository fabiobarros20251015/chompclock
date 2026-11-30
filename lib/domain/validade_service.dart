import 'models.dart';

class ValidadeService {
  const ValidadeService();
  // UTC construído a partir dos componentes evita diferenças de horário de verão.
  int diasAte(DateTime data, DateTime agora) =>
      DateTime.utc(data.year, data.month, data.day)
          .difference(DateTime.utc(agora.year, agora.month, agora.day)).inDays;

  bool deveAlertar(ItemInventario item, DateTime agora, int antecedencia) =>
      item.quantidadeMilli > 0 && item.validade != null &&
      diasAte(item.validade!, agora) <= antecedencia;

  String chaveLeitura(int utilizadorId, ItemInventario item) =>
      '$utilizadorId:${item.id}:${item.validade?.toIso8601String()}';
}
