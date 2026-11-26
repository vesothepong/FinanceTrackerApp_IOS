
namespace FinanceTracker.Api.DTOs;

public record CreateTransactionRequest(
    string? Title,
    decimal Amount,
    Guid CategoryId,
    DateOnly? Date
);
