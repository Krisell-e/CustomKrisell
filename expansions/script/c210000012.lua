--Polipo Swampnemic
--Monstruo de Efecto | AGUA | Aqua | Nivel 3 | ATK 1000 / DEF 1000
local s,id=GetID()

function s.initial_effect(c)
    --[[ Efecto 1: Puedes descartar esta carta;
         añade a tu mano 1 Mágica de Campo en tu Deck que mencione monstruos Aqua.
         (Solo puedes usar este efecto de "Polipo Swampnemic" una vez por turno.) ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SEARCH+CATEGORY_TOHAND)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_HAND)
    e1:SetCountLimit(1,id)  -- ← 1 vez por turno
    e1:SetCost(s.thcost)
    e1:SetTarget(s.thtg)
    e1:SetOperation(s.thop)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Si esta carta está en tu Cementerio y todos los monstruos que controlas son Aqua:
         puedes equipar esta carta a 1 Monstruo de Fusión Aqua que controles.
         Ese monstruo gana el siguiente efecto:
         ● Si esta carta fuera a ser destruida en batalla o por efecto de una carta,
           destruye 1 carta equipada a esta carta en su lugar.
         (Solo puedes usar este efecto de "Polipo Swampnemic" una vez por turno.) ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_EQUIP)
    e2:SetType(EFFECT_TYPE_IGNITION)
    e2:SetRange(LOCATION_GRAVE)
    e2:SetCountLimit(1,id)  -- ← 1 vez por turno
    e2:SetCondition(s.eqcon)
    e2:SetTarget(s.eqtg)
    e2:SetOperation(s.eqop)
    c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO 1: Descartar → Buscar Field Spell
-- ============================================

-- Costo: descartar esta carta
function s.thcost(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then return c:IsDiscardable() end
    Duel.SendtoGrave(c,REASON_COST+REASON_DISCARD)
end

-- Filter: Field Spell que se pueda añadir a la mano
function s.thfilter(c)
    return c:IsType(TYPE_FIELD) and c:IsType(TYPE_SPELL) and c:IsAbleToHand()
end

-- Target
function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.thfilter,tp,LOCATION_DECK,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end

-- Operation
function s.thop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local g=Duel.SelectMatchingCard(tp,s.thfilter,tp,LOCATION_DECK,0,1,1,nil)
    if #g>0 then
        Duel.SendtoHand(g,nil,REASON_EFFECT)
        Duel.ConfirmCards(1-tp,g)
    end
end

-- ============================================
-- EFECTO 2: Equipar desde GY a un Aqua Fusion
-- ============================================

-- Verifica si todos los monstruos que controlas son Aqua
function s.aquaonlycheck(tp)
    local g=Duel.GetFieldGroup(tp,LOCATION_MZONE,0)
    if #g==0 then return false end
    return g:FilterCount(Card.IsRace,nil,RACE_AQUA)==#g
end

-- Condition
function s.eqcon(e,tp,eg,ep,ev,re,r,rp)
    return s.aquaonlycheck(tp)
end

-- Filter: Aqua Fusion en tu Campo
function s.eqfilter(c)
    return c:IsFaceup() and c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION)
end

-- Target
function s.eqtg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.eqfilter(chkc) end
    if chk==0 then
        return Duel.IsExistingTarget(s.eqfilter,tp,LOCATION_MZONE,0,1,nil)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
    Duel.SelectTarget(tp,s.eqfilter,tp,LOCATION_MZONE,0,1,1,nil)
    Duel.SetOperationInfo(0,CATEGORY_EQUIP,e:GetHandler(),1,0,0)
end

-- Operation
function s.eqop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    local tc=Duel.GetFirstTarget()
    if not c:IsRelateToEffect(e) or not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end

    Duel.Equip(tp,c,tc)

    -- Efecto de equipamiento para que no se destruya
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_EQUIP_LIMIT)
    e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e1:SetValue(s.eqlimit)
    e1:SetReset(RESET_EVENT+RESETS_STANDARD)
    c:RegisterEffect(e1)

    -- Efecto de reemplazo de destrucción en el monstruo equipado
    local e2=Effect.CreateEffect(c)
    e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
    e2:SetCode(EFFECT_DESTROY_REPLACE)
    e2:SetTarget(s.reptg)
    e2:SetOperation(s.repop)
    e2:SetReset(RESET_EVENT+RESETS_STANDARD)
    tc:RegisterEffect(e2)
end

-- Límite de equipamiento
function s.eqlimit(e,c)
    return c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION)
end

-- Target del reemplazo: verifica que haya al menos 1 carta equipada destruible
function s.reptg(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then
        return c:IsReason(REASON_BATTLE+REASON_EFFECT)
            and c:GetEquipGroup():IsExists(Card.IsDestructable,1,nil)
    end
    return Duel.SelectEffectYesNo(tp,c,96)
end

-- Operation: destruir 1 carta equipada en lugar del monstruo
function s.repop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    local g=c:GetEquipGroup():Filter(Card.IsDestructable,nil)
    if #g>0 then
        Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
        local dg=g:Select(tp,1,1,nil)
        Duel.Destroy(dg,REASON_EFFECT+REASON_REPLACE)
    end
end