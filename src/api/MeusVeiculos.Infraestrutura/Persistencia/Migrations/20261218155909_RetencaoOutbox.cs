using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MeusVeiculos.Infraestrutura.Persistencia.Migrations
{
    /// <inheritdoc />
    public partial class RetencaoOutbox : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "FinalizadaEm",
                table: "Outbox",
                type: "timestamp with time zone",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "FinalizadaEm",
                table: "Outbox");
        }
    }
}
