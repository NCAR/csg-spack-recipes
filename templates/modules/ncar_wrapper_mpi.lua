{% extends "ncar_default.lua" %}
{% block footer %}

-- If wrapper is loaded, make sure mpi wrappers are removed at unload
local wrapper_path = os.getenv("NCAR_WRAPPER_MPI_PATH")

if wrapper_path then
    prepend_path("PATH", wrapper_path)
end

local compiler_env = os.getenv("NCAR_BUILD_ENV_COMPILER")
pushenv("NCAR_BUILD_ENV", compiler_env .. "-{{ spec.name }}-{{ spec.version }}")
{% if spec.name == "openmpi" and spec.satisfies("fabrics=ofi") %}

-- Derecho (Slingshot; lnx on CPU nodes, cxi on GPU nodes): settings by node type, inside PBS
-- jobs only, so a login shell carried into a job (qsub -V) doesn't bring the wrong set. NGPUS
-- is set by ncarenv.
if os.getenv("PBS_JOBID") then
    if (tonumber(os.getenv("NGPUS") or "0") or 0) > 0 then
        -- GPU nodes: pml ob1 (Open MPI smcuda shared memory with CUDA IPC within a node, btl ofi
        -- on cxi between nodes) instead of the lnx MTL. lnx/shm crashes on device buffers
        -- (known issue libfabric-251-lnx-gpu-alltoall-segv) and cxi can't register CUDA
        -- managed memory on the MTL path (openmpi-ofi-cxi-managed-memory-register).
        unsetenv("OMPI_MCA_mtl_ofi_provider_include")
        setenv("OMPI_MCA_pml", "ob1")
        setenv("OMPI_MCA_btl", "self,smcuda,ofi")
        setenv("OMPI_MCA_btl_ofi_mode", "2")
        setenv("OMPI_MCA_opal_common_ofi_provider_include", "cxi")
        setenv("FI_PROVIDER", "cxi")
        -- Device-buffer collectives through UCC -> NCCL -> aws-ofi-nccl (cxi); host buffers
        -- stay on Open MPI's tuned collectives (OMPI_UCC_TUNE=host:0).
        setenv("OMPI_MCA_coll_ucc_enable", "1")
        setenv("OMPI_MCA_coll_ucc_priority", "100")
        setenv("OMPI_UCC_CLS", "basic")
        setenv("OMPI_UCC_CL_BASIC_TLS", "nccl,ucp")
        setenv("OMPI_UCC_TUNE", "host:0")
        setenv("UCX_MEM_EVENTS", "no")
        depends_on("aws-ofi-nccl")
    else
        -- CPU nodes: XPMEM single-copy for on-node messages; no device buffers here.
        setenv("OMPI_MCA_mtl_ofi_disable_hmem", "1")
        setenv("FI_SHM_USE_XPMEM", "1")
    end
end
{% endif %}

{% endblock %}
