{
  formats,
  name,
  server,
  caFile,
  certFile,
  keyFile,
  user ? name,
  cluster ? "kubernetes",
  context ? "default",
}:
(formats.yaml {}).generate "${name}.kubeconfig" {
  apiVersion = "v1";
  kind = "Config";
  clusters = [{
    name = cluster;
    cluster = {
      inherit server;
      certificate-authority = caFile;
    };
  }];
  users = [{
    name = user;
    user = {
      client-certificate = certFile;
      client-key = keyFile;
    };
  }];
  contexts = [{
    name = context;
    context = { inherit cluster user; };
  }];
  current-context = context;
}
