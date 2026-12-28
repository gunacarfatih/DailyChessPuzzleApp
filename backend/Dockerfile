
# 1. Aşama: .NET 10 SDK ile projeyi derle
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build

WORKDIR /src

# Proje dosyalarını kopyala
COPY DailyChessPuzzleApi/DailyChessPuzzleApi.csproj DailyChessPuzzleApi/
COPY ReusableCaching/ReusableCaching.csproj ReusableCaching/

# NuGet paketlerini yükle
RUN dotnet restore DailyChessPuzzleApi/DailyChessPuzzleApi.csproj

# Kaynak kodlarını kopyala
COPY DailyChessPuzzleApi/ DailyChessPuzzleApi/
COPY ReusableCaching/ ReusableCaching/

# API'yi yayınla
RUN dotnet publish DailyChessPuzzleApi/DailyChessPuzzleApi.csproj \
    -c Release \
    -o /app/publish \
    --no-restore

# 2. Aşama: Yalnızca çalışma zamanı
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS final

# SECURITY_RUNTIME_MINIMUM_10_0_16
RUN dotnet --list-runtimes \
    && dotnet --list-runtimes | awk '{ split($2,v,/[.]/); if (v[1] == 10 && v[2] == 0 && v[3] ~ /^[0-9]+$/ && v[3] >= 16) { if ($1 == "Microsoft.NETCore.App") core=1; if ($1 == "Microsoft.AspNetCore.App") aspnet=1 } } END { exit !(core && aspnet) }'

RUN apt-get update \
    && apt-get install -y --no-install-recommends libgssapi-krb5-2 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=build /app/publish .

ENV ASPNETCORE_HTTP_PORTS=8080
ENV ASPNETCORE_ENVIRONMENT=Production

EXPOSE 8080

ENTRYPOINT ["dotnet", "DailyChessPuzzleApi.dll"]
