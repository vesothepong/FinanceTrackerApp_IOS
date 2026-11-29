
namespace FinanceTracker.Api.DTOs;

public record TransactionDto(
    Guid Id,
    string Title,
    decimal Amount,
    string Type,
    string Category,
    Guid CategoryId,
    DateOnly Date
);
