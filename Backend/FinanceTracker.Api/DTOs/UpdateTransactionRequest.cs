namespace FinanceTracker.Api.DTOs;

public record UpdateTransactionRequest(
    string? Title,
    decimal Amount,
    Guid CategoryId,
    DateOnly? Date
);