{
  lib,
  melpaBuild,
  emacsPackages,
}:
melpaBuild {
  pname = "dashboard-switch";
  version = "1.0.0";

  src = ./.;

  packageRequires = with emacsPackages; [ dashboard ];

  meta = {
    homepage = "https://github.com/theobori/dashboard-switch";
    description = "Display DDNet player informations on Dashboard";
    license = lib.licenses.gpl3Plus;
    maintainers = with lib.maintainers; [ theobori ];
  };
}
