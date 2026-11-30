
using Microsoft.EntityFrameworkCore;
using FinanceTracker.Api.DTOs;

var builder = WebApplication.CreateBuilder(args);

// Database connection
var connectionString =
    builder.Configuration.GetConnectionString("Ledger")
    ?? throw new InvalidOperationException(
        "Missing the Ledger connection string."
    );

builder.Services.AddDbContext<LedgerDbContext>(options =>
    options.UseNpgsql(connectionString));

builder.Services.AddScoped<TransactionService>();

var app = builder.Build();

// Apply database migrations
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider
        .GetRequiredService<LedgerDbContext>();

    await db.Database.MigrateAsync();
}

// Health check
app.MapGet("/", () => Results.Ok(new
{
    status = "Healthy",
    application = "FinanceTracker API"
}));

// Get transactions
app.MapGet("/api/transactions", async (
    TransactionService transactionService,
    CancellationToken cancellationToken) =>
{
    return await transactionService.GetAllAsync(
        cancellationToken);
});

// Get categories
app.MapGet("/api/categories", async (
    TransactionService transactionService,
    CancellationToken cancellationToken) =>
{
    return await transactionService.GetCategoriesAsync(
        cancellationToken);
});

// Create transaction
app.MapPost("/api/transactions", async (
    CreateTransactionRequest request,
    TransactionService transactionService,
    CancellationToken cancellationToken) =>
{
    return await transactionService.CreateAsync(
        request,
        cancellationToken);
});

// Update transaction
app.MapPut("/api/transactions/{id:guid}", async (
    Guid id,
    UpdateTransactionRequest request,
    TransactionService transactionService,
    CancellationToken cancellationToken) =>
{
    return await transactionService.UpdateAsync(
        id,
        request,
        cancellationToken);
});

// Delete transaction
app.MapDelete("/api/transactions/{id:guid}", async (
    Guid id,
    TransactionService transactionService,
    CancellationToken cancellationToken) =>
{
    return await transactionService.DeleteAsync(
        id,
        cancellationToken);
});

app.Run();
