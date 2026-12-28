using DailyChessPuzzleApi.Helpers;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Responses;
using Microsoft.AspNetCore.Mvc;

namespace DailyChessPuzzleApi.Controllers;

public abstract class SocialControllerBase : ControllerBase
{
    protected int CurrentUserId
    {
        get
        {
            if (!RequestIdentityHelper.TryParseUserIdClaim(
                    User, out var userId) ||
                userId <= 0)
            {
                throw new AppException(
                    401, "INVALID_ACCESS_TOKEN");
            }

            return userId;
        }
    }

    protected IActionResult Success<T>(T data)
    {
        return Ok(ResponseFactory.Success(
            HttpContext,
            "Operation completed successfully.",
            data));
    }

    protected IActionResult Completed()
    {
        return Success(new { completed = true });
    }
}
