using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed class PracticeStartRequest
{
    public PracticeDifficulty? Difficulty { get; set; }

    public string[] Themes { get; set; } = [];
}