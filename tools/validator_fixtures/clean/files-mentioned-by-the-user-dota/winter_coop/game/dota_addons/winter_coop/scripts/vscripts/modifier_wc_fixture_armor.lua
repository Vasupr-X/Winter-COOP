modifier_wc_fixture_armor = class({})

function modifier_wc_fixture_armor:IsHidden()
    return false
end

function modifier_wc_fixture_armor:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE,
    }
end

function modifier_wc_fixture_armor:GetModifierPhysicalArmorBase_Percentage()
    return 0
end
