{
	boot = {
		kernelParams = [
			"intel_iommu=on"
			"iommu=pt"
		];
		kernelModules = [
			"vfio_pci"
			"vfio_iommu_type1"
		];
		extraModprobeConfig = ''
			options kvm ignore_msrs=1 report_ignored_msrs=0
		'';
	};
}
