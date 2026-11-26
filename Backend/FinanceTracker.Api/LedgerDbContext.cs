using Microsoft.EntityFrameworkCore;

public sealed class Category
{
    public Guid Id { get; set; }
    public required string Name { get; set; }
    public required string Type { get; set; }
}

public sealed class LedgerEntry
{
    public Guid Id { get; set; }
    public required string Title { get; set; }
    public decimal Amount { get; set; }
    public DateOnly Date { get; set; }

    public Guid CategoryId { get; set; }
    public Category Category { get; set; } = null!;
}

public sealed class LedgerDbContext(DbContextOptions<LedgerDbContext> options)
    : DbContext(options)
{
    public DbSet<Category> Categories => Set<Category>();
    public DbSet<LedgerEntry> Transactions => Set<LedgerEntry>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        var foodId = Guid.Parse("00000000-0000-0000-0000-000000000011");
        var salaryId = Guid.Parse("00000000-0000-0000-0000-000000000012");

        var categories = modelBuilder.Entity<Category>();
        categories.ToTable("categories");
        categories.HasData(
            new Category { Id = foodId, Name = "Food", Type = "expense" },
            new Category { Id = salaryId, Name = "Salary", Type = "income" }
        );

        var transactions = modelBuilder.Entity<LedgerEntry>();
        transactions.ToTable("transactions");
        transactions.Property(t => t.Amount).HasPrecision(12, 2);
        transactions.HasOne(t => t.Category)
            .WithMany()
            .HasForeignKey(t => t.CategoryId)
            .OnDelete(DeleteBehavior.Restrict);

        transactions.HasData(
            new LedgerEntry
            {
                Id = Guid.Parse("00000000-0000-0000-0000-000000000001"),
                Title = "Lunch",
                Amount = 8.50m,
                Date = new DateOnly(2026, 11, 22),
                CategoryId = foodId
            },
            new LedgerEntry
            {
                Id = Guid.Parse("00000000-0000-0000-0000-000000000002"),
                Title = "Salary",
                Amount = 400.00m,
                Date = new DateOnly(2026, 11, 20),
                CategoryId = salaryId
            }
        );
    }
}