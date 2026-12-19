using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MeusVeiculos.Infraestrutura.Persistencia.Migrations
{
    /// <inheritdoc />
    public partial class Reauthentication : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "ReautenticadaEm",
                table: "Sessoes",
                type: "timestamp with time zone",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "ReautenticadaEm",
                table: "Sessoes");
        }
    }
}
