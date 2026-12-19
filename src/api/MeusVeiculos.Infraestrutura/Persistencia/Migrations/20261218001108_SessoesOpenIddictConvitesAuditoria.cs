using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MeusVeiculos.Infraestrutura.Persistencia.Migrations
{
    /// <inheritdoc />
    public partial class SessoesOpenIddictConvitesAuditoria : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameTable("RefreshTokens", newName: "RefreshTokensLegado");

            migrationBuilder.AddColumn<Guid>(
                name: "IdOffline",
                table: "Veiculos",
                type: "uuid",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Autorizacao",
                table: "Sessoes",
                type: "text",
                nullable: true);

            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "ValidaAte",
                table: "Sessoes",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "Convites",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    Email = table.Column<string>(type: "text", nullable: false),
                    Hash = table.Column<string>(type: "text", nullable: false),
                    Expira = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    Encerrado = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Convites", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Eventos",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    Tipo = table.Column<string>(type: "text", nullable: false),
                    Resultado = table.Column<string>(type: "text", nullable: false),
                    Correlacao = table.Column<string>(type: "text", nullable: false),
                    Contexto = table.Column<string>(type: "text", nullable: true),
                    Instante = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Eventos", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Veiculos_ProprietarioId_IdOffline",
                table: "Veiculos",
                columns: new[] { "ProprietarioId", "IdOffline" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Sessoes_Autorizacao",
                table: "Sessoes",
                column: "Autorizacao",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Convites_Hash",
                table: "Convites",
                column: "Hash",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Eventos_Instante",
                table: "Eventos",
                column: "Instante");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "Convites");

            migrationBuilder.DropTable(
                name: "Eventos");

            migrationBuilder.DropIndex(
                name: "IX_Veiculos_ProprietarioId_IdOffline",
                table: "Veiculos");

            migrationBuilder.DropIndex(
                name: "IX_Sessoes_Autorizacao",
                table: "Sessoes");

            migrationBuilder.DropColumn(
                name: "IdOffline",
                table: "Veiculos");

            migrationBuilder.DropColumn(
                name: "Autorizacao",
                table: "Sessoes");

            migrationBuilder.DropColumn(
                name: "ValidaAte",
                table: "Sessoes");

            migrationBuilder.RenameTable("RefreshTokensLegado", newName: "RefreshTokens");
        }
    }
}
