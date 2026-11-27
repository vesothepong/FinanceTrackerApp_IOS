
using Microsoft.EntityFrameworkCore;
using FinanceTracker.Api.DTOs;

public sealed class TransactionService(LedgerDbContext db)
{
    private static readonly TimeZoneInfo LedgerTimeZone =
        TimeZoneInfo.FindSystemTimeZoneById("Asia/Phnom_Penh");

    public async Task<IResult> CreateAsync(
        CreateTransactionRequest request,
        CancellationToken cancellationToken)
    {
        // 1. Validate title
        var title = request.Title?.Trim();

        if (string.IsNullOrWhiteSpace(title))
        {
            return Results.ValidationProblem(
                new Dictionary<string, string[]>
                {
                    ["title"] = ["Enter a title."]
                });
        }

        // 2. Validate amount
        if (request.Amount <= 0 ||
            request.Amount > 9_999_999_999.99m ||
            decimal.Round(request.Amount, 2) != request.Amount)
        {
            return Results.ValidationProblem(
                new Dictionary<string, string[]>
                {
                    ["amount"] =
                    ["Enter a positive USD amount with up to two decimal places."]
                });
        }

        // 3. Validate transaction date
        var localNow = TimeZoneInfo.ConvertTime(
            DateTimeOffset.UtcNow,
            LedgerTimeZone);

        var today = DateOnly.FromDateTime(localNow.DateTime);

        if (request.Date is not { } date || date > today)
        {
            return Results.ValidationProblem(
                new Dictionary<string, string[]>
                {
                    ["date"] = ["Choose today or an earlier date."]
                });
        }

        // 4. Find category
        var category = await db.Categories.SingleOrDefaultAsync(
            c => c.Id == request.CategoryId,
            cancellationToken);

        if (category is null)
        {
            return Results.ValidationProblem(
                new Dictionary<string, string[]>
                {
                    ["categoryId"] = ["Choose an existing category."]
                });
        }

        // 5. Create transaction
        var entry = new LedgerEntry
        {
            Id = Guid.NewGuid(),
            Title = title,
            Amount = request.Amount,
            Date = date,
            CategoryId = category.Id
        };

        // 6. Save to PostgreSQL
        db.Transactions.Add(entry);

        await db.SaveChangesAsync(cancellationToken);

        // 7. Prepare response
        var result = new TransactionDto(
            entry.Id,
            entry.Title,
            entry.Amount,
            category.Type,
            category.Name,
            entry.Date);

        return Results.Json(
            result,
            statusCode: StatusCodes.Status201Created);
    }

    public async Task<IResult> GetAllAsync(
        CancellationToken cancellationToken)
    {
        var items = await db.Transactions
            .OrderByDescending(t => t.Date)
            .ThenBy(t => t.Id)
            .Select(t => new TransactionDto(
                t.Id,
                t.Title,
                t.Amount,
                t.Category.Type,
                t.Category.Name,
                t.Date))
            .ToListAsync(cancellationToken);

        return Results.Ok(new
        {
            items,
            hasMore = false
        });
    }
    
    public async Task<IResult> GetCategoriesAsync(
    CancellationToken cancellationToken)
    {
        var categories = await db.Categories
            .OrderBy(c => c.Name)
            .Select(c => new
            {
                c.Id,
                c.Name,
                c.Type
            })
            .ToListAsync(cancellationToken);

        return Results.Ok(categories);
    }

}
