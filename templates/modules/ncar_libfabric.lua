{% extends "ncar_default.lua" %}
{% block footer %}

-- Each MPI runs on its own libfabric: cray-mpich on Cray's (external), openmpi on Spack's
-- build. Loading the other one would silently move cray-mpich onto an untested libfabric, or
-- point openmpi's tools and NCAR_* build variables at a libfabric it doesn't use. Lmod's
-- conflict() can't be used: during a cray-mpich <-> openmpi family swap the old MPI is still
-- loaded when this module loads. LMOD_FAMILY_MPI already names the new MPI by then.
if mode() == "load" then
    local mpi = os.getenv("LMOD_FAMILY_MPI")
{% if spec.external %}
    if mpi == "openmpi" then
        LmodError("libfabric/{{ spec.version }} (Cray) is for cray-mpich; openmpi uses its own libfabric module.")
    end
{% else %}
    if mpi == "cray-mpich" then
        LmodError("libfabric/{{ spec.version }} is for openmpi; cray-mpich uses Cray's libfabric (the default libfabric module).")
    end
{% endif %}
end

{% endblock %}
