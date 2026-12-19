FROM dart:3.14.2-sdk AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get --enforce-lockfile
COPY lib ./lib
COPY bin ./bin
RUN dart compile exe bin/server.dart -o /app/campus-bites-api

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /app/campus-bites-api /usr/local/bin/campus-bites-api
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/campus-bites-api"]
