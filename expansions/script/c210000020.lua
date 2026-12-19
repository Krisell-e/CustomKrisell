--Rexxo Vanguard of the Windsearchers
--Monstruo de Efecto | VIENTO | Tuner | Nivel 5
local s,id=GetID()
local SET_WINDSACRED=0xDAF3 -- ← Cambia esto por el setcode real de "Windsacred" en tu .cdb

function s.initial_effect(c)
    --[[ Efecto 1: Si controlas un monstruo de atributo Viento,
         puedes Invocar esta carta de Modo Especial (desde tu mano).
         Invocación inherente (no es una activación de efecto, no entra en cadena).
         No es una vez por turno. ]]
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_SPSUMMON_PROC)
    e1:SetProperty(EFFECT_FLAG_UNCOPYABLE)
    e1:SetRange(LOCATION_HAND)
    e1:SetCondition(s.spcon)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Puedes equipar a esta carta 1 monstruo Windsacred
         directamente desde el Deck como una Mágica de Equipo.
         (Solo puedes usar este efecto una vez por turno) ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_EQUIP)
    e2:SetType(EFFECT_TYPE_IGNITION)
    e2:SetRange(LOCATION_MZONE)
    e2:SetCountLimit(1)
    e2:SetTarget(s.eqtg)
    e2:SetOperation(s.eqop)
    c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO 1: Invocación Especial inherente desde la mano
-- ============================================

-- Condición: controlas al menos 1 monstruo VIENTO boca arriba
function s.spcon(e,c)
    if c==nil then return true end
    local tp=c:GetControler()
    return Duel.IsExistingMatchingCard(aux.FaceupFilter(Card.IsAttribute,ATTRIBUTE_WIND),tp,LOCATION_MZONE,0,1,nil)
        and Duel.GetLocationCount(tp,LOCATION_MZONE)>0
end

-- ============================================
-- EFECTO 2: Equipar 1 Windsacred desde el Deck
-- ============================================

-- Filter: monstruo Windsacred en el Deck que no esté prohibido equiparse
function s.eqfilter(c)
    return c:IsSetCard(SET_WINDSACRED) and c:IsMonster() and not c:IsForbidden()
end

function s.eqtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return e:GetHandler():IsFaceup()
            and Duel.IsExistingMatchingCard(s.eqfilter,tp,LOCATION_DECK,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_EQUIP,nil,1,tp,LOCATION_DECK)
end

function s.eqop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if not c:IsRelateToEffect(e) or c:IsFacedown() then return end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
    local g=Duel.SelectMatchingCard(tp,s.eqfilter,tp,LOCATION_DECK,0,1,1,nil)
    local tc=g:GetFirst()
    if tc then
        Duel.Equip(tp,tc,c)

        -- Límite de equipamiento para que quede ligado a esta carta
        local e1=Effect.CreateEffect(c)
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_EQUIP_LIMIT)
        e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
        e1:SetValue(s.eqlimit)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD)
        tc:RegisterEffect(e1)
    end
end

-- El equipamiento solo es válido mientras esté equipado a su objetivo original
function s.eqlimit(e,c)
    return c==e:GetHandler():GetEquipTarget()
end