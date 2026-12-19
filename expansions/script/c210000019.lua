--lymphocytes Swampnemic
--Scripted for EDOPro
local s,id=GetID()

function s.initial_effect(c)
    --[[Effect 1: You can reveal this card and 1 "Swampnemic" card in your hand;
    shuffle them into the Deck, and if you do, Special Summon 1 Level 3 Aqua monster from your Deck.--]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_TODECK+CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_HAND)
    e1:SetCountLimit(1,id)
    e1:SetCost(s.spcost)
    e1:SetTarget(s.sptg)
    e1:SetOperation(s.spop)
    c:RegisterEffect(e1)
    
    --[[Effect 2: If this card is used as Fusion Material for the Fusion Summon of an Aqua monster:
    You can Special Summon this card from your GY.--]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
    e2:SetCode(EVENT_BE_MATERIAL)
    e2:SetProperty(EFFECT_FLAG_DELAY)
    e2:SetCountLimit(1,id+1)
    e2:SetCondition(s.spcon2)
    e2:SetTarget(s.sptg2)
    e2:SetOperation(s.spop2)
    c:RegisterEffect(e2)
end

-- Filter: "Swampnemic" card in hand (excluding self)
function s.swfilter(c)
    return c:IsSetCard(0x1389) and not c:IsCode(id) and c:IsAbleToDeckAsCost()
end

-- Filter: Level 3 Aqua monster in deck
function s.spfilter(c,e,tp)
    return c:IsRace(RACE_AQUA) and c:IsLevel(3) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end

-- Effect 1: Cost - reveal this card + 1 Swampnemic from hand, shuffle both into Deck
function s.spcost(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then
        return c:IsAbleToDeckAsCost()
            and Duel.IsExistingMatchingCard(s.swfilter,tp,LOCATION_HAND,0,1,c)
    end
    -- Selecciona 1 Swampnemic de la mano (excluyendo esta carta)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_CONFIRM)
    local tc=Duel.SelectMatchingCard(tp,s.swfilter,tp,LOCATION_HAND,0,1,1,c):GetFirst()
    -- Agrupa esta carta + la seleccionada
    local g=Group.FromCards(c,tc)
    -- Revela ambas al oponente
    Duel.ConfirmCards(1-tp,g)
    -- Baraja ambas al deck
    Duel.SendtoDeck(g,tp,SEQ_DECKSHUFFLE,REASON_COST)
end

-- Effect 1: Target
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
            and Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_DECK,0,1,nil,e,tp)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_DECK)
end

-- Effect 1: Operation
function s.spop(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local g=Duel.SelectMatchingCard(tp,s.spfilter,tp,LOCATION_DECK,0,1,1,nil,e,tp)
    if #g>0 then
        Duel.SpecialSummon(g,0,tp,tp,false,false,POS_FACEUP)
    end
end

-- Effect 2: Condition - used as Fusion Material for an Aqua Fusion Monster
function s.spcon2(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    local rc=c:GetReasonCard()
    -- FIX: c:IsReason(REASON_FUSION) en lugar de r==REASON_FUSION
    -- porque el reason puede ser un bitmask (REASON_FUSION + REASON_MATERIAL)
    return c:IsLocation(LOCATION_GRAVE) 
        and c:IsReason(REASON_FUSION) 
        and rc~=nil 
        and rc:IsRace(RACE_AQUA)
end

-- Effect 2: Target
function s.sptg2(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then
        return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
            and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
end

-- Effect 2: Operation
function s.spop2(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if c:IsRelateToEffect(e) then
        Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP)
    end
end