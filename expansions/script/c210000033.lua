-- Goresacred Touch
-- ID: 210000033
local s,id=GetID()
local SET_WINDSACRED = 0xDAF3
local SET_GORESACRED = 0xDAF4

function s.initial_effect(c)
    -- Efecto 0: Esta carta siempre es tratada como "Windsacred"
    local e0 = Effect.CreateEffect(c)
    e0:SetType(EFFECT_TYPE_SINGLE)
    e0:SetCode(EFFECT_ADD_SETCODE)
    e0:SetValue(SET_WINDSACRED)
    c:RegisterEffect(e0)

    -- Efecto 1: Equipar a un monstruo en el campo (una vez por turno)
    local e1 = Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id, 0))
    e1:SetCategory(CATEGORY_EQUIP)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_HAND + LOCATION_MZONE)
    e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e1:SetCountLimit(1, id)
    e1:SetTarget(s.eqtg)
    e1:SetOperation(s.eqop)
    c:RegisterEffect(e1)

    -- Efecto 2a: El monstruo equipado tiene sus efectos negados
    local e2 = Effect.CreateEffect(c)
    e2:SetType(EFFECT_TYPE_EQUIP)
    e2:SetCode(EFFECT_DISABLE)
    e2:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
    c:RegisterEffect(e2)

    -- Efecto 2b: El Nivel del monstruo equipado pasa a ser 6
    local e3 = Effect.CreateEffect(c)
    e3:SetType(EFFECT_TYPE_EQUIP)
    e3:SetCode(EFFECT_CHANGE_LEVEL_FINAL)
    e3:SetValue(6)
    c:RegisterEffect(e3)

    -- Efecto 2c: No puede usarse como material excepto para un monstruo "Goresacred"
    -- (Synchro, Fusión, Xyz y Link; el Ritual no tiene constante nativa en EDOPro)
    local e4a = Effect.CreateEffect(c)
    e4a:SetType(EFFECT_TYPE_EQUIP)
    e4a:SetCode(EFFECT_CANNOT_BE_SYNCHRO_MATERIAL)
    e4a:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e4a:SetValue(s.matlimit)
    c:RegisterEffect(e4a)

    local e4b = Effect.CreateEffect(c)
    e4b:SetType(EFFECT_TYPE_EQUIP)
    e4b:SetCode(EFFECT_CANNOT_BE_FUSION_MATERIAL)
    e4b:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e4b:SetValue(s.matlimit)
    c:RegisterEffect(e4b)

    local e4c = Effect.CreateEffect(c)
    e4c:SetType(EFFECT_TYPE_EQUIP)
    e4c:SetCode(EFFECT_CANNOT_BE_XYZ_MATERIAL)
    e4c:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e4c:SetValue(s.matlimit)
    c:RegisterEffect(e4c)

    local e4d = Effect.CreateEffect(c)
    e4d:SetType(EFFECT_TYPE_EQUIP)
    e4d:SetCode(EFFECT_CANNOT_BE_LINK_MATERIAL)
    e4d:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e4d:SetValue(s.matlimit)
    c:RegisterEffect(e4d)
end

-- ============================================
-- EFECTO 1: Equipar a un monstruo en el campo
-- ============================================
function s.eqfilter(c)
    return c:IsFaceup() and c:IsMonster() and not c:IsForbidden()
end

function s.eqtg(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
    local c = e:GetHandler()
    if chkc then
        return chkc:IsLocation(LOCATION_MZONE) and s.eqfilter(chkc)
    end
    if chk == 0 then
        return Duel.GetLocationCount(tp, LOCATION_SZONE) > 0
            and Duel.IsExistingTarget(s.eqfilter, tp, LOCATION_MZONE, LOCATION_MZONE, 1, nil)
    end
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
    Duel.SelectTarget(tp, s.eqfilter, tp, LOCATION_MZONE, LOCATION_MZONE, 1, 1, nil)
    Duel.SetOperationInfo(0, CATEGORY_EQUIP, c, 1, 0, 0)
end

function s.eqop(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    local tc = Duel.GetFirstTarget()
    if not c:IsRelateToEffect(e) then return end
    if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end
    if Duel.GetLocationCount(tp, LOCATION_SZONE) <= 0 then return end
    if Duel.Equip(tp, c, tc, true) then
        local e1 = Effect.CreateEffect(c)
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_EQUIP_LIMIT)
        e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
        e1:SetValue(function(e, ec) return ec == e:GetLabelObject() end)
        e1:SetReset(RESET_EVENT + RESETS_STANDARD)
        e1:SetLabelObject(tc)
        c:RegisterEffect(e1)
    end
end

-- ============================================
-- EFECTO 2c: Restricción de material
-- ============================================

-- Devuelve true si el monstruo que se está invocando NO es "Goresacred"
-- (bloqueando así el uso del monstruo equipado como material para ese tipo de invocación)
function s.matlimit(e, c)
    return not c:IsSetCard(SET_GORESACRED)
end