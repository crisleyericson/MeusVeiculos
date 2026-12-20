FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY . .
RUN dotnet publish MeusVeiculos.Api -c Release -o /out

FROM mcr.microsoft.com/dotnet/aspnet:10.0
COPY --from=smtp_ca ca.crt /usr/local/share/ca-certificates/staging-smtp-ca.crt
RUN update-ca-certificates && mkdir -p /app/keys && chown app /app/keys
WORKDIR /app
COPY --from=build /out .
USER app
CMD ["dotnet", "MeusVeiculos.Api.dll"]
