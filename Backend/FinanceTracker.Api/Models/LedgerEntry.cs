public sealed class LedgerEntry
{
    public Guid Id { get; set; }
    public required string Title { get; set; }
    public decimal Amount { get; set; }
    public DateOnly Date { get; set; }

    public Guid CategoryId { get; set; }
    public Category Category { get; set; } = null!;
}
