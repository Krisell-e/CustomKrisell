--Leukosyte Swampnemic
--Monstruo de Fusión de Efecto | AGUA | Aqua | Nivel 3 | ATK 1000 / DEF 1000
--2 monstruos Aqua
local s,id=GetID()

function s.initial_effect(c)
    --Fusion Summon
    c:EnableReviveLimit()
    Fusion.AddProcMixN(c,true,false,aux.FilterBoolFunctionEx(Card.IsRace,RACE_AQUA),2)

    --[[ Efecto 1: Una vez por turno: puedes enviar al Cementerio cualquier cantidad de cartas
         equipadas a monstruos Aqua que controles; todos los monstruos "Swampnemic" que controles
         ganan 1000 ATK por cada carta enviada al Cementerio hasta el final de este turno,
         y además, este turno, ocasionas la mitad de daño de batalla. ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_TOGRAVE+CATEGORY_ATKCHANGE)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_MZONE)
    e1:SetCountLimit(1)
    e1:SetTarget(s.atktg)
    e1:SetOperation(s.atkop)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Si esta carta es destruida en batalla o por efecto de una carta:
         puedes equiparla a 1 monstruo Aqua que controles. ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_EQUIP)
    e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
    e2:SetCode(EVENT_DESTROYED)
    e2:SetProperty(EFFECT_FLAG_DELAY+EFFECT_FLAG_DAMAGE_STEP)
    e2:SetTarget(s.eqtg)
    e2:SetOperation(s.eqop)
    c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO 1: Enviar equipos → Boost ATK + mitad de daño
-- ============================================

-- Filter: cartas equipadas a monstruos Aqua que controles
function s.eqfilter(c)
    return c:IsType(TYPE_EQUIP) and c:GetEquipTarget() and c:GetEquipTarget():IsRace(RACE_AQUA)
end

-- Target
function s.atktg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.IsExistingMatchingCard(s.eqfilter,tp,LOCATION_SZONE,0,1,nil) end
    Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,nil,1,tp,LOCATION_SZONE)
end

-- Operation
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
    local g=Duel.SelectMatchingCard(tp,s.eqfilter,tp,LOCATION_SZONE,0,1,99,nil)
    if #g==0 then return end
    local ct=Duel.SendtoGrave(g,REASON_EFFECT)
    if ct==0 then return end

    -- Ganar 1000 ATK por cada carta enviada a todos los Swampnemic
    local sg=Duel.GetMatchingGroup(s.atkfilter,tp,LOCATION_MZONE,0,nil)
    for tc in aux.Next(sg) do
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_UPDATE_ATTACK)
        e1:SetValue(ct*1000)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e1)
    end

    -- Ocasionar la mitad de daño de batalla este turno
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_CHANGE_DAMAGE)
    e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
    e2:SetTargetRange(1,0)
    e2:SetValue(s.damval)
    e2:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e2,tp)
end

function s.atkfilter(c)
    return c:IsFaceup() and c:IsSetCard(0x1389)
end

function s.damval(e,re,val,r,rp,rc)
    if r&REASON_BATTLE>0 then return math.floor(val/2) end
    return val
end

-- ============================================
-- EFECTO 2: Equipar a un Aqua cuando es destruida
-- ============================================

function s.eqfilter2(c)
    return c:IsFaceup() and c:IsRace(RACE_AQUA)
end

function s.eqtg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.eqfilter2(chkc) end
    if chk==0 then
        return Duel.IsExistingTarget(s.eqfilter2,tp,LOCATION_MZONE,0,1,nil)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
    Duel.SelectTarget(tp,s.eqfilter2,tp,LOCATION_MZONE,0,1,1,nil)
    Duel.SetOperationInfo(0,CATEGORY_EQUIP,e:GetHandler(),1,0,0)
end

function s.eqop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    local tc=Duel.GetFirstTarget()
    if c:IsRelateToEffect(e) and tc and tc:IsRelateToEffect(e) and tc:IsFaceup() then
        Duel.Equip(tp,c,tc)
        -- Efecto de equipamiento para que no se destruya
        local e1=Effect.CreateEffect(c)
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_EQUIP_LIMIT)
        e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
        e1:SetValue(s.eqlimit)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD)
        c:RegisterEffect(e1)
    end
end

function s.eqlimit(e,c)
    return c:IsRace(RACE_AQUA)
end
