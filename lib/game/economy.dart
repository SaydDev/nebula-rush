import 'dart:math' as math;

import 'levels.dart';

/// Regras de moedas. Puras e testadas.

/// Prêmio por vencer uma fase. A primeira vitória vale mais; repetir ainda rende.
int levelReward({required int level, required int stars, required bool firstClear}) {
  final base = 50 + level * 8 + (isBossLevel(level) ? 100 : 0);
  final starBonus = 1 + (stars - 1) * 0.25;
  final value = base * starBonus * (firstClear ? 1 : 0.4);
  return (value / 5).round() * 5;
}

/// Moedas do modo Infinito: as coletadas + um bônus pela pontuação.
int endlessReward(int score) => math.min(600, score ~/ 400);

/// Presente diário: cresce com a sequência de dias (volta ao começo depois do 7º).
const dailyGiftValues = [100, 150, 200, 250, 300, 400, 600];

int dailyGiftValue(int streak) => dailyGiftValues[(math.max(1, streak) - 1) % dailyGiftValues.length];

/// Vídeo opcional na loja do hangar: moedas grátis, com limite diário.
const freeCoinsAmount = 100;
const freeCoinsPerDay = 5;

/// Dia no formato AAAA-MM-DD (horário local).
String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// Diferença em dias entre duas chaves de dia.
int daysBetween(String from, String to) {
  final a = DateTime.parse(from), b = DateTime.parse(to);
  return DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}
