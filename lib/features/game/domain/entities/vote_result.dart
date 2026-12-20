enum VoteOutcomeType { eliminated, tieSkip, tieRevote }

class VoteResult {
  final VoteOutcomeType outcome;
  final String? targetPlayerId;
  final List<String> tiedPlayerIds;
  final Map<String, int> tally;

  const VoteResult({
    required this.outcome,
    this.targetPlayerId,
    this.tiedPlayerIds = const [],
    this.tally = const {},
  });

  bool get hasWinnerCandidate =>
      outcome == VoteOutcomeType.eliminated && targetPlayerId != null;
}
