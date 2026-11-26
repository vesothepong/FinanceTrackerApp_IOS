using Microsoft.EntityFrameworkCore;
using FinanceTracker.Api.DTOs;
var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration.GetConnectionString("Ledger")
    ?? throw new InvalidOperationException("Missing the Ledger connection string.");

builder.Services.AddDbContext<LedgerDbContext>(options =>
    options.UseNpgsql(connectionString));

builder.Services.AddScoped<TransactionService>();

var app = builder.Build();

app.MapGet("/api/transactions", async (
    TransactionService transactionService,
    CancellationToken cancellationToken) =>
{
    return await transactionService.GetAllAsync(
        cancellationToken);
});

//
app.MapGet("/api/categories", async (
    LedgerDbContext db,
    CancellationToken cancellationToken) =>
{
    return await db.Categories
        .OrderBy(c => c.Name)
        .Select(c => new { c.Id, c.Name, c.Type })
        .ToListAsync(cancellationToken);
});


app.MapPost("/api/transactions", async (
    CreateTransactionRequest request,
    TransactionService transactionService,
    CancellationToken cancellationToken) =>
{
    return await transactionService.CreateAsync(
        request,
        cancellationToken);
});
///

app.Run();