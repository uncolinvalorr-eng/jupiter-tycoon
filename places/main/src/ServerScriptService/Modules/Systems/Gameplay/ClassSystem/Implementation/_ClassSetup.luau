--!strict

const ClassCatalog = require("@game/ServerScriptService/Modules/Data/ClassCatalog")

const ClassSharedService = require("../SystemPackage/ClassSharedService")

local Module = {}

function Module:Init()
	ClassSharedService:SetClasses(ClassCatalog.Order)
end

return Module
