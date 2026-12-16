export function getPracticeOutcomeText(outcome: number | string): string {
  switch (outcome) {
    case 1:
    case 'Solved':
      return 'webPracticeOutcomeSolved';

    case 2:
    case 'Skipped':
      return 'webPracticeOutcomeSkipped';

    case 3:
    case 'SolutionRevealed':
      return 'webPracticeOutcomeRevealed';

    default:
      return 'Bilinmiyor';
  }
}

export function formatPracticeDuration(seconds: number): string {
  if (!Number.isFinite(seconds) || seconds < 0) {
    return '—';
  }

  const total = Math.floor(seconds);
  const hours = Math.floor(total / 3600);
  const minutes = Math.floor((total % 3600) / 60);
  const remaining = total % 60;

  if (hours > 0) {
    return `${hours} sa ${minutes} dk`;
  }

  if (minutes > 0) {
    return `${minutes} dk ${remaining} sn`;
  }

  return `${remaining} sn`;
}
